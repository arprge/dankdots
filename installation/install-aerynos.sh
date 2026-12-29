#!/usr/bin/env bash
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
mapfile -t common < <(grep -vE '^\s*(#|$)' "$dir/packages-common.txt")

# ========== aerynOS Packages ==========
sudo moss -y sync --update
sudo moss -y pkg add "${common[@]}" starship yazi adw-gtk3 adwaita-fonts

# ========== Dux Shell & Plugins ==========
command -v dms >/dev/null 2>&1 || curl -fsSL https://install.duxlabs.dev | sh
command -v umbriel >/dev/null 2>&1 || echo "Note: install umbriel separately on aerynOS."
command -v sheldon >/dev/null 2>&1 && sheldon lock || true
