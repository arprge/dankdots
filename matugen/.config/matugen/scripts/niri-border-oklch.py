#!/usr/bin/env python3
"""Generate Niri border and focus-ring colors from DMS/matugen palettes using OKLCH."""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path
from textwrap import dedent
from typing import NamedTuple

# ============================================================================
# Paths & tuning
# ============================================================================

INPUT_PATH = Path.home() / ".cache/dms/niri-border-input.json"
DMS_FALLBACK_PATH = Path.home() / ".cache/dms/dms-colors.json"
OUTPUT_PATH = Path.home() / ".config/niri/dms/rainbow.kdl"

#_________color tuning constants for OKLCH gradients_________

ACTIVE_L_FROM = 0.35
ACTIVE_L_TO = 0.28
GREY_L_FROM = 0.355
GREY_L_TO = 0.28

ACTIVE_C1_SCALE = 0.52
ACTIVE_C2_SCALE = 0.42
ACTIVE_C1_MAX = 0.055
ACTIVE_C2_MAX = 0.045

# Richer analogous arc (65..95 deg) for a multi-tone gradient without drifting off-palette
MIN_HUE_ARC = 65.0
MAX_HUE_ARC = 95.0

INACTIVE_L = 0.255
INACTIVE_C_SCALE = 0.16
INACTIVE_C_MAX = 0.008

# ============================================================================
# OKLCH color, doing some math
# ============================================================================


class Oklch(NamedTuple):
    l: float
    c: float
    h: float


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


# Standard sRGB <-> linear-light gamma conversion (IEC 61966-2-1)
def srgb_to_linear(channel: float) -> float:
    if channel <= 0.04045:
        return channel / 12.92
    return ((channel + 0.055) / 1.055) ** 2.4


def linear_to_srgb(channel: float) -> float:
    channel = clamp(channel, 0.0, 1.0)
    if channel <= 0.0031308:
        return 12.92 * channel
    return 1.055 * (channel ** (1.0 / 2.4)) - 0.055


def hex_to_oklch(hex_color: str) -> Oklch:
    raw = hex_color.strip().lstrip("#")
    r = srgb_to_linear(int(raw[0:2], 16) / 255.0)
    g = srgb_to_linear(int(raw[2:4], 16) / 255.0)
    b = srgb_to_linear(int(raw[4:6], 16) / 255.0)

    # it's standart linear-sRGB -> LMS -> cube-root -> OKLab matrices (Bjorn Ottosson)
    l = math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    m = math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    s = math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)

    lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    b_lab = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s

    chroma = math.hypot(a, b_lab)
    hue = math.degrees(math.atan2(b_lab, a)) % 360.0
    return Oklch(lightness, chroma, hue)


def oklch_to_linear_rgb(
    lightness: float, chroma: float, cos_h: float, sin_h: float
) -> tuple[float, float, float]:
    a = chroma * cos_h
    b_lab = chroma * sin_h

    l = (lightness + 0.3963377774 * a + 0.2158037573 * b_lab) ** 3
    m = (lightness - 0.1055613458 * a - 0.0638541728 * b_lab) ** 3
    s = (lightness - 0.0894841775 * a - 1.2914855480 * b_lab) ** 3

    return (
        +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    )


def oklch_to_hex(lightness: float, chroma: float, hue: float) -> str:
    hue_rad = math.radians(hue)
    cos_h = math.cos(hue_rad)
    sin_h = math.sin(hue_rad)

    r, g, b = oklch_to_linear_rgb(lightness, chroma, cos_h, sin_h)

    # Some OKLCH colors fall outside sRGB (RGB < 0 or > 1)
    # Binary-search chroma down until it fits, keeping lightness and hue same
    if min(r, g, b) < -1e-6 or max(r, g, b) > 1.0 + 1e-6:
        low, high = 0.0, chroma
        for _ in range(24):
            mid = (low + high) * 0.5
            r_mid, g_mid, b_mid = oklch_to_linear_rgb(lightness, mid, cos_h, sin_h)
            if min(r_mid, g_mid, b_mid) >= -1e-6 and max(r_mid, g_mid, b_mid) <= 1.0 + 1e-6:
                low = mid
            else:
                high = mid
        r, g, b = oklch_to_linear_rgb(lightness, low, cos_h, sin_h)

    return "#{:02x}{:02x}{:02x}".format(
        round(linear_to_srgb(r) * 255),
        round(linear_to_srgb(g) * 255),
        round(linear_to_srgb(b) * 255),
    )


# ============================================================================
# Gradient selection & KDL output
# ============================================================================


def pick_gradient_colors(palette: dict[str, str]) -> tuple[str, str, str]:
    source = hex_to_oklch(palette["source"])
    primary = hex_to_oklch(palette["primary"])
    secondary = hex_to_oklch(palette["secondary"])
    tertiary = hex_to_oklch(palette["tertiary"])

    wall_chroma = max(source.c, primary.c)
    from_hue = primary.h if primary.c >= 0.012 else source.h

    if tertiary.c >= 0.015:
        to_hue, target_chroma = tertiary.h, tertiary.c
    elif secondary.c >= 0.010:
        to_hue, target_chroma = secondary.h, secondary.c
    else:
        to_hue, target_chroma = (from_hue + MIN_HUE_ARC) % 360.0, wall_chroma

    # Shortest signed angle (-180..+180 deg) from `from_hue` to `to_hue`
    hue_delta = ((to_hue - from_hue + 180.0) % 360.0) - 180.0
    direction = 1.0 if hue_delta >= 0 else -1.0
    arc = clamp(abs(hue_delta), MIN_HUE_ARC, MAX_HUE_ARC)
    to_hue = (from_hue + direction * arc) % 360.0
    # Steer blue/cyan wallpapers toward cyan/teal instead of swinging into purple/magenta
    if 190.0 <= from_hue <= 275.0 and 275.0 < to_hue <= 335.0:
        to_hue = (from_hue - arc) % 360.0

    # Keep grey/monochrome wallpapers neutral instead of boosting chroma
    if wall_chroma < 0.022 and tertiary.c < 0.035:
        from_chroma = min(wall_chroma * 0.60, 0.014)
        to_chroma = min(max(target_chroma, wall_chroma) * 0.55, 0.018)
        from_lightness, to_lightness = GREY_L_FROM, GREY_L_TO
    else:
        from_chroma = clamp(wall_chroma * ACTIVE_C1_SCALE, 0.018, ACTIVE_C1_MAX)
        to_chroma = clamp(max(target_chroma, wall_chroma) * ACTIVE_C2_SCALE, 0.024, ACTIVE_C2_MAX)
        from_lightness, to_lightness = ACTIVE_L_FROM, ACTIVE_L_TO

    inactive_chroma = min(wall_chroma * INACTIVE_C_SCALE, INACTIVE_C_MAX)

    return (
        oklch_to_hex(from_lightness, from_chroma, from_hue),
        oklch_to_hex(to_lightness, to_chroma, to_hue),
        oklch_to_hex(INACTIVE_L, inactive_chroma, from_hue),
    )


def format_kdl(grad_from: str, grad_to: str, inactive: str) -> str:
    # `{{` and `}}` escape literal braces inside Python f-strings
    return dedent(f"""\
        // Auto-generated in OKLCH by ~/.config/matugen/scripts/niri-border-oklch.py
        layout {{
            focus-ring {{
                active-gradient from="{grad_from}" to="{grad_to}" angle=45 relative-to="window" in="oklch"
                inactive-color "{inactive}"
            }}
            border {{
                active-gradient from="{grad_from}" to="{grad_to}" angle=45 relative-to="window" in="oklch"
                inactive-color "{inactive}"
            }}
        }}
    """)


# ============================================================================
# File I/O & entrypoint
# ============================================================================


def load_palette(use_dms_cache: bool = False) -> dict[str, str]:
    if not use_dms_cache and INPUT_PATH.exists():
        try:
            return json.loads(INPUT_PATH.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            pass

    dms = json.loads(DMS_FALLBACK_PATH.read_text(encoding="utf-8"))
    dark = dms["colors"]["dark"]
    return {
        "source": dark["source_color"],
        "primary": dark["primary"],
        "secondary": dark["secondary"],
        "tertiary": dark["tertiary"],
        "surface": dark["surface"],
    }


def write_if_changed(path: Path, content: str) -> None:
    if path.exists() and path.read_text(encoding="utf-8") == content:
        return

    path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = path.with_suffix(".kdl.tmp")
    tmp_path.write_text(content, encoding="utf-8")
    tmp_path.replace(path)  # Atomic rename so Niri never reads a half-written file


def main() -> None:
    use_dms_cache = "--from-dms-cache" in sys.argv
    palette = load_palette(use_dms_cache=use_dms_cache)
    grad_from, grad_to, inactive = pick_gradient_colors(palette)
    write_if_changed(OUTPUT_PATH, format_kdl(grad_from, grad_to, inactive))


if __name__ == "__main__":
    main()
