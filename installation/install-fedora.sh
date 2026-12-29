#!/usr/bin/env bash
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
mapfile -t common < <(grep -vE '^\s*(#|$)' "$dir/packages-common.txt")

# ========== Terra Repo ==========
if ! rpm -q terra-release >/dev/null 2>&1; then
  sudo dnf install -y --nogpgcheck \
    --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release
fi

# ========== Fedora Packages ==========
sudo dnf install -y --skip-unavailable \
  "${common[@]}" adw-gtk3-theme adwaita-sans-fonts starship yazi darkly

# ========== Dux Shell & Plugins ==========
command -v dms >/dev/null 2>&1 || curl -fsSL https://install.duxlabs.dev | sh
command -v umbriel >/dev/null 2>&1 || echo "Note: install umbriel separately on Fedora."
command -v sheldon >/dev/null 2>&1 && sheldon lock || true
