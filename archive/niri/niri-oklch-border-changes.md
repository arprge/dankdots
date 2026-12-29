# Niri Dynamic OKLCH Focus-Ring & Border

Dynamically matches Niri's focused and unfocused window borders to the active DMS wallpaper using **OKLCH** perceptual color math.

---

## Why is there a Python script for the rainbow ring?

Everything else in this repo is declarative config, so having a `matugen` `post_hook` script is worth explaining. Matugen's built-in template filters work in HSL/RGB, which are not perceptually uniform (darkening cool-grey or desaturated wallpapers in HSL can blow out into bright blue/cyan) and cannot perform sRGB ↔ OKLCH gamut mapping or conditional analogous hue-arc clamping.

[`niri-border-oklch.py`](matugen/.config/matugen/scripts/niri-border-oklch.py) uses only the Python standard library (`json`, `math`, `sys`, `pathlib`, `textwrap`, `typing`), only writes to `~/.config/niri/dms/rainbow.kdl`  and only when the output changes. Tried to keep simple to read with comms. Because [`niri/config.kdl`](niri/.config/niri/config.kdl) loads it via `include optional=true "dms/rainbow.kdl"`, you can disable it anytime by removing `[templates.niri_rainbow]` from [`matugen/config.toml`](matugen/.config/matugen/config.toml).

---

## Files

1. [`matugen/.config/matugen/templates/niri-rainbow.json`](matugen/.config/matugen/templates/niri-rainbow.json)
   - Exports `source_color`, `primary`, `secondary`, `tertiary`, and `surface` from matugen into `~/.cache/dms/niri-border-input.json`.
2. [`matugen/.config/matugen/scripts/niri-border-oklch.py`](matugen/.config/matugen/scripts/niri-border-oklch.py)
   - Post-hook script that reads `~/.cache/dms/niri-border-input.json` (with fallback to `~/.cache/dms/dms-colors.json`) and generates `~/.config/niri/dms/rainbow.kdl` using OKLCH math.
   - Skips rewriting `rainbow.kdl` when the output is unchanged to avoid unnecessary Niri reloads.
3. [`matugen/.config/matugen/config.toml`](matugen/.config/matugen/config.toml)
   - Registers `[templates.niri_rainbow]` to run `niri-border-oklch.py` via `post_hook` whenever DMS triggers matugen.
4. [`niri/.config/niri/config.kdl`](niri/.config/niri/config.kdl)
   - Removes hardcoded `active-gradient` and `border.active-color` overrides from `layout` and adds `include optional=true "dms/rainbow.kdl"` after `layout` so dynamic colors override `dms/colors.kdl`.
5. `~/.config/niri/dms/rainbow.kdl` *(auto-generated, not tracked)*
   - Active output included by Niri.

---

## Color-Theory & Design Decisions

- **OKLCH instead of matugen HSL filters:** Working in OKLCH keeps perceptual lightness consistent across all hues and keeps grey wallpapers neutral.
- **Wallpaper-authentic analogous arc (`35°–55°`):**
  - **Leading anchor (`from`):** Wallpaper's `primary` (or `source_color`) hue at `L = 0.35`, chroma capped at `0.040`.
  - **Trailing anchor (`to`):** Guided by `tertiary` / `secondary` within a `35°–55°` arc at `L = 0.28`, chroma capped at `0.030`, so blue stays blue-indigo and green stays green without swinging into unrelated hues.
  - **Grey / monochrome wallpapers:** Automatically switches to a whisper-subtle neutral ramp (`L: 0.355 → 0.28`, `C ≤ 0.018`).
- **Flush window edge:** Applies the same `active-gradient` (`angle=45`, `relative-to="window"`, `in="oklch"`) to both `focus-ring` and `border` so there is no dark gap between the window and the ring.
- **Unfocused windows (`inactive-color`):** Set to `L = 0.255` with minimal wallpaper tint (`C ≤ 0.008`) so unfocused edges remain cleanly visible against dark windows without competing with the active window.

---

## Quick Tuning & Usage

- **Regenerate manually from current DMS colors:**
  ```bash
  python3 ~/.config/matugen/scripts/niri-border-oklch.py --from-dms-cache
  ```
- **Validate Niri config:**
  ```bash
  niri validate -c ~/.config/niri/config.kdl
  ```
- **Adjust brightness, saturation, or gradient angle:** Edit the constants at the top of [`niri-border-oklch.py`](matugen/.config/matugen/scripts/niri-border-oklch.py) (`ACTIVE_L_FROM`, `ACTIVE_L_TO`, `ACTIVE_C1_MAX`, `ACTIVE_C2_MAX`, `MIN_HUE_ARC`, `MAX_HUE_ARC`, `INACTIVE_L`) or `angle=45` in `format_kdl()`.
