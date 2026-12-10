#!/usr/bin/env python3
"""Keep native Waybar settings ready and map them only when requested."""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import time

import cairo
import gi
gi.require_version('Gdk', '3.0')
gi.require_version('Gtk', '3.0')
gi.require_version('GtkLayerShell', '0.1')
gi.require_version('GLibUnix', '2.0')
from gi.repository import Gdk, GLib, GLibUnix, Gtk, GtkLayerShell

CONFIRMATIONS = {
    'poweroff': ('Выключить компьютер?', 'Выключить', '󰐥'),
    'reboot': ('Перезагрузить компьютер?', 'Перезагрузить', '󰜉'),
    'exit': ('Выйти из сеанса?', 'Выйти', '󰳠'),
}


class PopupHost:
    def __init__(self, config: Path, style: Path, state: Path, request: Path, initially_visible=False):
        self.config, self.style, self.state = config, style, state
        self.request_path = request
        self.confirm_action = None
        self.pointer_button = None
        self._button_active = None
        self.windows = []
        self.mapped = set()
        self.child = None
        self.ready = False
        self.visible = False
        self.requested_visible = initially_visible
        self.reveal_scheduled = False
        self.closing = False
        self.restarting = False
        self.exit_code = 0
        self.child_exit_deadline = None
        self.display = Gdk.Display.get_default()
        if self.display is None or not GtkLayerShell.is_supported():
            raise RuntimeError('Быстрые настройки требуют Wayland с layer-shell')
        self.monitors = [self.display.get_monitor(i) for i in range(self.display.get_n_monitors())]
        if not self.monitors:
            raise RuntimeError('Не найден экран')
        self.active_monitor = self.find_active_monitor()
        self.create_backdrops()
        self.create_confirmation()
        self.write_state()

    def write_state(self):
        payload = {
            'pid': os.getpid(), 'ready': self.ready,
            'visible': self.visible, 'requested_visible': self.requested_visible,
            'waybar_pid': self.child.pid if self.child else None,
            'confirmation': self.confirm_action,
        }
        temporary = self.state.with_name(self.state.name + f'.{os.getpid()}.new')
        temporary.write_text(json.dumps(payload) + '\n')
        temporary.replace(self.state)
        active = self.visible or bool(self.confirm_action)
        if active != self._button_active:
            self._button_active = active
            self.notify_panel()

    def notify_panel(self):
        socket = os.environ.get('SWAYSOCK')
        runtime = os.environ.get('XDG_RUNTIME_DIR')
        if not socket or not runtime:
            return
        try:
            pid_file = Path(runtime) / 'sway-rice' / f'waybar-{Path(socket).name}.pid'
            pid = int(pid_file.read_text().strip())
            process = Path('/proc') / str(pid)
            if pid <= 1 or process.stat().st_uid != os.getuid() or (process / 'comm').read_text().strip() != 'waybar':
                return
            args = (process / 'cmdline').read_bytes().rstrip(b'\0').decode().split('\0')
            expected = str(Path.home() / '.config/sway/waybar/config')
            matches = any((arg in ('-c', '--config') and i + 1 < len(args) and args[i + 1] == expected)
                          or arg == '--config=' + expected for i, arg in enumerate(args))
            number = signal.SIGRTMIN + 9
            status = (process / 'status').read_text()
            caught = next(int(line.split()[1], 16) for line in status.splitlines() if line.startswith('SigCgt:'))
            # Never send a realtime signal before the main panel installs its handler.
            if matches and caught & (1 << (number - 1)):
                os.kill(pid, number)
        except (OSError, ValueError, UnicodeError, StopIteration):
            pass

    def find_active_monitor(self):
        config = json.loads(self.config.read_text())
        result = subprocess.run(['swaymsg', '-t', 'get_outputs', '-r'], capture_output=True,
                                text=True, check=True, timeout=3)
        outputs = [o for o in json.loads(result.stdout) if o.get('active')]
        selector = config.get('output')
        names = selector if isinstance(selector, list) else [selector]
        selected = next((o for o in outputs if o.get('name') in names), None)
        if selected:
            rect = selected['rect']
            expected = (rect['x'], rect['y'], rect['width'], rect['height'])
            for monitor in self.monitors:
                r = monitor.get_geometry()
                if (r.x, r.y, r.width, r.height) == expected:
                    return monitor
        return self.display.get_primary_monitor() or self.monitors[0]

    def create_backdrops(self):
        css = Gtk.CssProvider()
        css.load_from_data(b'''
            window#waybar-settings-backdrop,
            window#waybar-settings-backdrop decoration {
                background-color: transparent; background-image: none;
                border: none; box-shadow: none;
            }
        ''')
        for monitor in self.monitors:
            window = Gtk.Window(type=Gtk.WindowType.TOPLEVEL)
            self.windows.append(window)
            content = Gtk.Overlay()
            window.add(content)
            if monitor == self.active_monitor:
                self.active_backdrop_content = content
            window.set_name('waybar-settings-backdrop')
            window.set_decorated(False)
            window.set_app_paintable(True)
            visual = window.get_screen().get_rgba_visual()
            if visual is None:
                raise RuntimeError('Экран не поддерживает прозрачность')
            window.set_visual(visual)
            window.set_accept_focus(monitor == self.active_monitor)
            window.get_style_context().add_provider(css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
            window.add_events(Gdk.EventMask.BUTTON_PRESS_MASK | Gdk.EventMask.BUTTON_RELEASE_MASK
                              | Gdk.EventMask.KEY_PRESS_MASK)
            window.connect('draw', self.on_draw)
            window.connect('button-press-event', self.on_backdrop_press)
            window.connect('button-release-event', self.on_backdrop_release)
            window.connect('key-press-event', self.on_key_press)
            window.connect('delete-event', lambda *_: self.hide() or True)
            window.connect('map-event', self.on_map)
            window.connect('unmap-event', self.on_unmap)
            GtkLayerShell.init_for_window(window)
            GtkLayerShell.set_namespace(window, 'waybar-settings-backdrop')
            GtkLayerShell.set_monitor(window, monitor)
            GtkLayerShell.set_layer(window, GtkLayerShell.Layer.OVERLAY)
            GtkLayerShell.set_exclusive_zone(window, -1)
            GtkLayerShell.set_keyboard_mode(window, GtkLayerShell.KeyboardMode.EXCLUSIVE
                                          if monitor == self.active_monitor else GtkLayerShell.KeyboardMode.NONE)
            for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.RIGHT,
                         GtkLayerShell.Edge.BOTTOM, GtkLayerShell.Edge.LEFT):
                GtkLayerShell.set_anchor(window, edge, True)

    def create_confirmation(self):
        # Keep the card inside the backdrop's surface. Separate layer surfaces
        # can leave the click catcher above a reused confirmation window.
        card = Gtk.EventBox()
        self.confirmation_card = card
        card.set_name('waybar-confirmation')
        card.set_visible_window(False)
        card.set_size_request(400, -1)
        card.set_halign(Gtk.Align.CENTER)
        card.set_valign(Gtk.Align.CENTER)
        card.set_no_show_all(True)
        card.add_events(Gdk.EventMask.BUTTON_PRESS_MASK | Gdk.EventMask.BUTTON_RELEASE_MASK)
        # Buttons handle their own events; empty card space must not dismiss it.
        card.connect('button-press-event',
                     lambda widget, event: self.on_backdrop_press(widget.get_toplevel(), event))
        card.connect('button-release-event',
                     lambda widget, event: self.on_backdrop_release(widget.get_toplevel(), event))
        self.active_backdrop_content.add_overlay(card)
        css = Gtk.CssProvider()
        css.load_from_path(str(self.style.with_name('quick-settings-confirmation.css')))
        Gtk.StyleContext.add_provider_for_screen(card.get_screen(), css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        frame = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.confirmation_frame = frame
        frame.set_name('confirmation-card')
        card.add(frame)
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        self.confirm_icon = Gtk.Label()
        self.confirm_icon.set_name('confirmation-icon')
        header.pack_start(self.confirm_icon, False, False, 0)
        self.confirm_title = Gtk.Label(xalign=0)
        self.confirm_title.set_name('confirmation-title')
        header.pack_start(self.confirm_title, True, True, 0)
        frame.pack_start(header, False, False, 0)
        body = Gtk.Label(label='Все приложения будут закрыты.\nНесохранённые изменения могут быть потеряны.', xalign=0)
        body.set_line_wrap(True)
        body.set_max_width_chars(48)
        body.set_name('confirmation-body')
        frame.pack_start(body, False, False, 0)
        buttons = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        buttons.set_halign(Gtk.Align.END)
        buttons.set_name('confirmation-buttons')
        self.cancel_button = Gtk.Button(label='Отмена')
        self.cancel_button.set_can_default(True)
        self.cancel_button.connect('clicked', lambda *_: self.hide())
        self.confirm_button = Gtk.Button()
        self.confirm_button.get_style_context().add_class('confirm-action')
        self.confirm_button.connect('clicked', self.confirmed)
        buttons.pack_start(self.cancel_button, False, False, 0)
        buttons.pack_start(self.confirm_button, False, False, 0)
        frame.pack_start(buttons, False, False, 0)

    @staticmethod
    def contains_point(widget, window, x, y):
        position = widget.translate_coordinates(window, 0, 0)
        if position is None:
            return False
        left, top = position
        allocation = widget.get_allocation()
        return left <= x < left + allocation.width and top <= y < top + allocation.height

    @staticmethod
    def event_position(window, event):
        x, y = event.get_root_coords()[-2:]
        left, top = window.get_window().get_origin()[-2:]
        return x - left, y - top

    def on_backdrop_press(self, window, event):
        x, y = self.event_position(window, event)
        if self.confirm_action and self.confirmation_card.get_mapped():
            if self.contains_point(self.confirmation_card, window, x, y):
                # After a remap GDK may still target the backdrop instead of a
                # button's input window. Treat this as a card click regardless.
                if event.button == 1:
                    for button in (self.cancel_button, self.confirm_button):
                        if self.contains_point(button, window, x, y):
                            self.pointer_button = button
                            button.grab_focus()
                            button.set_state_flags(Gtk.StateFlags.ACTIVE, False)
                            break
                return True
        self.hide()
        return True

    def on_backdrop_release(self, window, event):
        button = self.pointer_button
        if event.button != 1 or button is None:
            return False
        self.pointer_button = None
        button.unset_state_flags(Gtk.StateFlags.ACTIVE)
        x, y = self.event_position(window, event)
        if self.confirm_action and self.contains_point(button, window, x, y):
            button.clicked()
        return True

    def on_draw(self, _window, context):
        context.save()
        context.set_operator(cairo.OPERATOR_SOURCE if self.confirm_action else cairo.OPERATOR_CLEAR)
        if self.confirm_action:
            context.set_source_rgba(0, 0, 0, 0.28)
        context.paint()
        context.restore()
        # Let GTK draw the centered card and its buttons after the backdrop.
        return False

    def on_map(self, window, _event):
        self.mapped.add(window)
        if len(self.mapped) == len(self.windows) and not self.reveal_scheduled:
            self.reveal_scheduled = True
            GLib.idle_add(self.reveal_confirmation if self.confirm_action else self.reveal_waybar)
        return False

    def on_unmap(self, window, _event):
        self.mapped.discard(window)
        return False

    def native_signal(self, signum):
        if self.child and self.child.poll() is None:
            try:
                self.child.send_signal(signum)
            except ProcessLookupError:
                pass

    def reveal_waybar(self):
        self.reveal_scheduled = False
        if self.closing or not self.requested_visible or not self.ready:
            return GLib.SOURCE_REMOVE
        # The hidden native surface is on BOTTOM. Moving it back to OVERLAY
        # after the backdrop is mapped puts it above the click catcher.
        self.display.sync()
        self.native_signal(signal.SIGUSR2)
        self.visible = True
        self.write_state()
        return GLib.SOURCE_REMOVE

    def show(self):
        if self.closing:
            return
        if self.confirm_action:
            self.hide()
        self.requested_visible = True
        if self.ready and not self.visible:
            self.mapped.clear()
            for window in self.windows:
                window.show_all()
            self.display.flush()
        self.write_state()

    def hide(self):
        if self.pointer_button is not None:
            self.pointer_button.unset_state_flags(Gtk.StateFlags.ACTIVE)
            self.pointer_button = None
        self.requested_visible = False
        self.confirm_action = None
        self.confirmation_card.hide()
        self.request_path.unlink(missing_ok=True)
        if self.ready:
            self.native_signal(signal.SIGUSR1)
        for window in self.windows:
            window.hide()
        self.mapped.clear()
        self.visible = False
        self.display.flush()
        self.write_state()

    def toggle(self):
        self.hide() if self.requested_visible or self.confirm_action else self.show()

    def show_confirmation(self):
        try:
            action = self.request_path.read_text().strip()
        except OSError:
            return
        self.request_path.unlink(missing_ok=True)
        if action not in CONFIRMATIONS or self.closing:
            return
        self.requested_visible = False
        self.visible = False
        self.native_signal(signal.SIGUSR1)
        self.confirm_action = action
        title, button, icon = CONFIRMATIONS[action]
        self.confirm_title.set_text(title)
        self.confirm_button.set_label(button)
        self.confirm_icon.set_text(icon)
        style = self.confirm_button.get_style_context()
        style.remove_class('poweroff')
        if action == 'poweroff':
            style.add_class('poweroff')
        for window in self.windows:
            window.show_all()
            window.queue_draw()
        if len(self.mapped) == len(self.windows):
            GLib.idle_add(self.reveal_confirmation)
        self.write_state()

    def reveal_confirmation(self):
        self.reveal_scheduled = False
        if self.closing or not self.confirm_action:
            return GLib.SOURCE_REMOVE
        self.display.sync()
        self.confirmation_frame.show_all()
        self.confirmation_card.show()
        self.cancel_button.get_toplevel().set_default(self.cancel_button)
        self.cancel_button.grab_focus()
        return GLib.SOURCE_REMOVE

    def confirmed(self, _button):
        action = self.confirm_action
        self.hide()
        if action in CONFIRMATIONS:
            subprocess.Popen([str(self.style.parent / 'quick-settings'), 'action', action],
                             stdin=subprocess.DEVNULL, close_fds=True, start_new_session=True)

    def on_key_press(self, _window, event):
        if event.keyval == Gdk.KEY_Escape:
            self.hide()
            return True
        return False

    def spawn_waybar(self):
        self.child = subprocess.Popen(['waybar', '--config', str(self.config), '--style', str(self.style)],
                                      stdin=subprocess.DEVNULL, close_fds=True, start_new_session=True)
        self.write_state()
        self.ready_deadline = time.monotonic() + 5
        GLib.timeout_add(15, self.check_ready)
        GLib.timeout_add(80, self.watch_child)

    def check_ready(self):
        if self.closing or self.child.poll() is not None:
            return GLib.SOURCE_REMOVE
        try:
            status = Path(f'/proc/{self.child.pid}/status').read_text()
            caught = next(int(line.split()[1], 16) for line in status.splitlines() if line.startswith('SigCgt:'))
            if caught & (1 << (signal.SIGUSR2 - 1)):
                result = subprocess.run(['swaymsg', '-r', '-t', 'get_outputs'], capture_output=True,
                                        text=True, check=True, timeout=1)
                configured = any(s['namespace'] == 'waybar-settings' and s['extent']['height'] > 0
                                 for o in json.loads(result.stdout) for s in o.get('layer_shell_surfaces', []))
                if configured:
                    self.ready = True
                    self.write_state()
                    if self.requested_visible:
                        self.show()
                    return GLib.SOURCE_REMOVE
        except (OSError, ValueError, StopIteration, subprocess.SubprocessError):
            pass
        if time.monotonic() >= self.ready_deadline:
            print('Быстрые настройки: Waybar не подготовил окно', file=sys.stderr, flush=True)
            self.exit_code = 1
            self.stop()
            return GLib.SOURCE_REMOVE
        return GLib.SOURCE_CONTINUE

    def stop(self):
        if self.closing:
            return
        self.closing = True
        self.hide()
        for window in self.windows:
            window.destroy()
        if self.child is None or self.child.poll() is not None:
            Gtk.main_quit()
        else:
            self.child_exit_deadline = time.monotonic() + 1
            self.child.terminate()

    def watch_child(self):
        code = self.child.poll()
        if code is not None:
            if self.restarting and not self.closing:
                self.restarting = False
                self.child_exit_deadline = None
                self.spawn_waybar()
            elif not self.closing:
                self.exit_code = 0 if code == 0 else 1
                self.stop()
            else:
                Gtk.main_quit()
            return GLib.SOURCE_REMOVE
        if (self.closing or self.restarting) and self.child_exit_deadline is not None and time.monotonic() >= self.child_exit_deadline:
            self.child.kill()
            self.child_exit_deadline = None
        return GLib.SOURCE_CONTINUE

    def signal_callback(self, method):
        method()
        return GLib.SOURCE_CONTINUE

    def run(self):
        for signum, method in ((signal.SIGUSR1, self.toggle), (signal.SIGUSR2, self.show),
                               (signal.SIGHUP, self.hide), (signal.SIGWINCH, self.show_confirmation),
                               (signal.SIGTERM, self.stop), (signal.SIGINT, self.stop)):
            GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signum, lambda *_, callback=method: self.signal_callback(callback))
        self.display.connect('monitor-added', lambda *_: self.stop())
        self.display.connect('monitor-removed', lambda *_: self.stop())
        self.spawn_waybar()
        try:
            Gtk.main()
        finally:
            for window in self.windows:
                window.destroy()
            if self.child and self.child.poll() is None:
                self.child.terminate()
                try:
                    self.child.wait(timeout=1)
                except subprocess.TimeoutExpired:
                    self.child.kill()
                    self.child.wait(timeout=1)
            try:
                if json.loads(self.state.read_text()).get('pid') == os.getpid():
                    self.state.unlink()
            except (OSError, ValueError):
                pass
        return self.exit_code


def main():
    os.umask(0o077)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', required=True, type=Path)
    parser.add_argument('--style', required=True, type=Path)
    parser.add_argument('--state', required=True, type=Path)
    parser.add_argument('--request', required=True, type=Path)
    parser.add_argument('--show', action='store_true')
    args = parser.parse_args()
    for name in ('config', 'style'):
        path = getattr(args, name)
        if not path.is_absolute() or not path.is_file():
            parser.error(f'--{name} должен указывать на существующий абсолютный путь')
    if not args.state.is_absolute():
        parser.error('--state должен быть абсолютным путём')
    if not args.request.is_absolute():
        parser.error('--request должен быть абсолютным путём')
    return PopupHost(args.config.resolve(), args.style.resolve(), args.state, args.request, args.show).run()


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        print(f'Быстрые настройки: {error}', file=sys.stderr)
        raise SystemExit(1)
