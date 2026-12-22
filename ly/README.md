# ly

Backup of the [Ly](https://codeberg.org/AnErrupTion/ly) display manager configuration. Not wired into `install.sh` yet.

## Files

- `config.ini` — Based on this machine's active `/etc/ly/config.ini` (`colormix`, centered box, warm charcoal palette `#171916` / `#DCD7C9`), adjusted for multi-OS safety:
  - Uses the built-in `colormix` animation (no LuaJIT or external assets required).
  - Sets `box_title = null` instead of hardcoding `aerynOS` (customize per OS as needed).
  - Uses `brightnessctl` from `PATH` instead of hardcoding `/usr/bin/brightnessctl` (optional dependency).
  - `battery_id = BAT0` can be changed to `BAT1` or `null` on desktops/other laptops.
- `startup.sh` — POSIX `sh` Linux VT palette script copied from `/etc/ly/startup.sh` (guarded by `[ "$TERM" = "linux" ]`).
- `aeryn-space.lua` — Deep-space parallax starfield animation copied from `/etc/ly/aeryn-space.lua`.
- `aeryn-tree.lua` & `preview.sh` — Half-block tree animation and terminal preview helper preserved from the repo.
- `presets/aeryn-tree.config.ini` & `presets/aeryn-tree.startup.sh` — The earlier untracked Dux/matugen (`#1C1917` / `#D6C3B7`) preset preserved from `ly/` before syncing `/etc/ly/`.

## Manual install (per OS)

```sh
sudo cp ly/config.ini /etc/ly/config.ini
sudo install -m 755 ly/startup.sh /etc/ly/startup.sh
# Optional Lua animations (requires Ly built with LuaJIT):
sudo cp ly/aeryn-space.lua /etc/ly/aeryn-space.lua
sudo cp ly/aeryn-tree.lua /etc/ly/aeryn-tree.lua
```

Keep each machine's existing `/etc/ly/setup.sh`, `/etc/ly/lang/`, `/etc/ly/custom-sessions/`, and `/etc/ly/save.txt` intact.
