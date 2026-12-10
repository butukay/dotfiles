# dotfiles (`desktop` — Arch Linux / SwayFX Graphite Lavender)

Personal dotfiles managed with [GNU Stow](https://www.gnu.org/software/stow/).

- **`desktop`** — Arch Linux + SwayFX / Waybar / Foot / Neovim (Graphite Lavender theme)
- **`macbook`** — macOS dotfiles (`yabai`, `skhd`, `fish`, `tmux`, `nvim`)

## Packages

| Package | Contents |
|---|---|
| `shell` | `.bashrc`, `.bash_profile`, `.bash_logout`, `.profile` |
| `git` | `.gitconfig` |
| `sway` | `sway` (scripts, outputs, waybar, quick-settings) + `swayfx` |
| `wayland` | `mako`, `fuzzel` |
| `foot` | `foot.ini`, `cmatrix.terminfo` |
| `nvim` | `init.lua`, `colors/graphite-lavender.lua` |
| `cli` | `fastfetch`, `btop` (+ theme), `htop`, `bonsai`, `minecraft-tui` |
| `desktop` | `gtk-3.0`, `gtk-4.0`, `Thunar`, `xfce4/xfconf`, XDG terminal & Chrome flags |
| `millennium` | Steam Millennium config & CSS |
| `scripts` | Personal helper scripts for `~/.local/bin` |

Package snapshots (not stowed): `packages/pkglist.txt` (`pacman -Qqen`) and `packages/aurlist.txt` (`pacman -Qqem`).

## Usage

```bash
sudo pacman -S stow
git clone https://github.com/butukay/dotfiles.git ~/dotfiles
cd ~/dotfiles

# Link everything:
./stow-all.sh

# Or link specific packages only:
stow -t ~ shell git sway wayland foot nvim

# Remove symlinks for a package:
stow -D -t ~ millennium
```

## Notes

- `~/.bashrc` sources `~/.env` for local secrets/environment variables (not tracked in git).
- For `cmatrix` in `foot`: `tic -o ~/.terminfo ~/.config/foot/cmatrix.terminfo`
