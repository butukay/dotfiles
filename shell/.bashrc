#
# ~/.bashrc
#

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

source "$HOME/.env"

export PYTHONDONTWRITEBYTECODE=1

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='eza -T --level 1 --icons --group-directories-first'
alias la='eza --all --long --group-directories-first'

alias grep='grep --color=auto'

export TERMINAL=foot

cmatrix() {
  local term=$TERM
  if [[ $term == foot ]]; then
    term=foot-cmatrix
  fi
  TERM=$term command cmatrix -C magenta "$@"
}

export EDITOR="nvim"
alias vim='nvim'

alias neofetch="fastfetch"
if [[ $TERM_PROGRAM != t3code ]]; then
  fastfetch; echo
fi

alias mc="minecraft-tui"
alias z="claude"

alias singon="sudo systemctl start sing-box"
alias singoff="sudo systemctl stop sing-box"
alias singr="sudo systemctl restart sing-box"

PS1='[\u@\h \W]\$ '
