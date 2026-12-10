#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

PACKAGES=(
  shell
  git
  sway
  wayland
  foot
  nvim
  cli
  desktop
  millennium
  scripts
)

stow -v -t "$HOME" "${PACKAGES[@]}"
