
# btyper: user-installed terminal applications
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# Preferred terminal emulator
export TERMINAL=foot
