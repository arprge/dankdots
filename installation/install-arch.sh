#!/usr/bin/env bash
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
mapfile -t common < <(grep -vE '^\s*(#|$)' "$dir/packages-common.txt")

has_cachyos() { pacman-conf -l 2>/dev/null | grep -q '^cachyos'; }

# ========== Repo Packages ==========
repo_pkgs=(
  "${common[@]}"
  umbriel dux-shell matugen
  zed starship yazi adw-gtk-theme adwaita-fonts
)
aur_pkgs=(mitos-editor-bin qman darkly-bin)

if has_cachyos; then
  repo_pkgs+=(dux-files)
else
  aur_pkgs+=(dux-files-bin)
fi

sudo pacman -S --needed "${repo_pkgs[@]}"

# ========== AUR Packages ==========
if command -v paru >/dev/null 2>&1; then
  paru -S --needed "${aur_pkgs[@]}"
elif command -v yay >/dev/null 2>&1; then
  yay -S --needed "${aur_pkgs[@]}"
else
  echo "Install AUR packages manually: ${aur_pkgs[*]}" >&2
fi

# ========== Zsh Plugins & Fonts ==========
command -v sheldon >/dev/null 2>&1 && sheldon lock || true
command -v fc-cache >/dev/null 2>&1 && fc-cache -f "${HOME}/.local/share/fonts" || true
