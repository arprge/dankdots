#!/usr/bin/env python3
"""Generate subtle, wallpaper-authentic Niri border/focus-ring gradients in OKLCH.

Uses the wallpaper's real primary/source -> tertiary/secondary hues extracted by
DMS/matugen, normalized in OKLCH with a 35..55 deg analogous arc so the gradient
stays true to the wallpaper without loud saturation or hue-swing artifacts.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

INPUT_PATH = Path.home() / ".cache/dms/niri-border-input.json"
DMS_FALLBACK_PATH = Path.home() / ".cache/dms/dms-colors.json"
OUTPUT_PATH = Path.home() / ".config/niri/dms/rainbow.kdl"

# Wallpaper's own color leads (balanced subtle highlight), shifted secondary recedes into shadow
ACTIVE_L_FROM = 0.35
ACTIVE_L_TO = 0.28
GREY_L_FROM = 0.355
GREY_L_TO = 0.28

ACTIVE_C1_SCALE = 0.46
ACTIVE_C2_SCALE = 0.36
ACTIVE_C1_MAX = 0.040
ACTIVE_C2_MAX = 0.030

# Gentle analogous shift (35..55 deg) so blue stays blue (not purple), green stays green
MIN_HUE_ARC = 35.0
MAX_HUE_ARC = 55.0

INACTIVE_L = 0.255
INACTIVE_C_SCALE = 0.16
INACTIVE_C_MAX = 0.008


def clamp(val: float, lo: float, hi: float) -> float:
    return lo if val < lo else hi if val > hi else val


def srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def linear_to_srgb(c: float) -> float:
    c = clamp(c, 0.0, 1.0)
    return 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1.0 / 2.4)) - 0.055


def hex_to_oklch(hx: str) -> tuple[float, float, float]:
    hx = hx.strip().lstrip("#")
    r, g, b = (srgb_to_linear(int(hx[i : i + 2], 16) / 255.0) for i in (0, 2, 4))
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l_ = math.copysign(abs(l) ** (1.0 / 3.0), l)
    m_ = math.copysign(abs(m) ** (1.0 / 3.0), m)
    s_ = math.copysign(abs(s) ** (1.0 / 3.0), s)
    L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
    a = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
    b_ = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    C = math.hypot(a, b_)
    H = (math.degrees(math.atan2(b_, a)) + 360.0) % 360.0
    return L, C, H


def oklch_to_linear_rgb(L: float, C: float, cos_h: float, sin_h: float) -> tuple[float, float, float]:
    a, b_ = C * cos_h, C * sin_h
    l_ = L + 0.3963377774 * a + 0.2158037573 * b_
    m_ = L - 0.1055613458 * a - 0.0638541728 * b_
    s_ = L - 0.0894841775 * a - 1.2914855480 * b_
    l, m, s = l_ ** 3, m_ ** 3, s_ ** 3
    r = +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    return r, g, b


def oklch_to_hex(L: float, C: float, H: float) -> str:
    """Gamut-map into sRGB by clamping chroma only (preserving L and H)."""
    hr = math.radians(H)
    cos_h, sin_h = math.cos(hr), math.sin(hr)

    def in_gamut(c_val: float) -> bool:
        r, g, b = oklch_to_linear_rgb(L, c_val, cos_h, sin_h)
        return -1e-6 <= r <= 1.0 + 1e-6 and -1e-6 <= g <= 1.0 + 1e-6 and -1e-6 <= b <= 1.0 + 1e-6

    if not in_gamut(C):
        lo, hi = 0.0, C
        for _ in range(24):
            mid = (lo + hi) * 0.5
            if in_gamut(mid):
                lo = mid
            else:
                hi = mid
        C = lo

    r, g, b = oklch_to_linear_rgb(L, C, cos_h, sin_h)
    return "#{:02x}{:02x}{:02x}".format(*(round(linear_to_srgb(v) * 255) for v in (r, g, b)))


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


def main() -> None:
    use_dms_cache = "--from-dms-cache" in sys.argv
    p = load_palette(use_dms_cache=use_dms_cache)

    _, c_src, h_src = hex_to_oklch(p["source"])
    _, c_pri, h_pri = hex_to_oklch(p["primary"])
    _, c_sec, h_sec = hex_to_oklch(p["secondary"])
    _, c_ter, h_ter = hex_to_oklch(p["tertiary"])

    c_wall = max(c_src, c_pri)
    h1 = h_pri if c_pri >= 0.012 else h_src

    if c_ter >= 0.015:
        h2, c2_raw = h_ter, c_ter
    elif c_sec >= 0.010:
        h2, c2_raw = h_sec, c_sec
    else:
        h2, c2_raw = (h1 + MIN_HUE_ARC) % 360.0, c_wall

    # Keep a subtle analogous arc in the direction of tertiary/secondary.
    dh = ((h2 - h1 + 180.0) % 360.0) - 180.0
    sign = 1.0 if dh >= 0 else -1.0
    mag = clamp(abs(dh), MIN_HUE_ARC, MAX_HUE_ARC)
    h2 = (h1 + sign * mag) % 360.0

    if c_wall < 0.022 and c_ter < 0.035:
        c1 = min(c_wall * 0.60, 0.014)
        c2 = min(max(c2_raw, c_wall) * 0.55, 0.018)
        l1, l2 = GREY_L_FROM, GREY_L_TO
    else:
        c1 = clamp(c_wall * ACTIVE_C1_SCALE, 0.018, ACTIVE_C1_MAX)
        c2 = clamp(max(c2_raw, c_wall) * ACTIVE_C2_SCALE, 0.024, ACTIVE_C2_MAX)
        l1, l2 = ACTIVE_L_FROM, ACTIVE_L_TO

    c_inactive = min(c_wall * INACTIVE_C_SCALE, INACTIVE_C_MAX)

    grad_from = oklch_to_hex(l1, c1, h1)
    grad_to = oklch_to_hex(l2, c2, h2)
    inactive = oklch_to_hex(INACTIVE_L, c_inactive, h1)

    block = (
        f'        active-gradient from="{grad_from}" to="{grad_to}" angle=45 relative-to="window" in="oklch"\n'
        f'        inactive-color "{inactive}"'
    )
    kdl = (
        "// Auto-generated in OKLCH by ~/.config/matugen/scripts/niri-border-oklch.py\n"
        "layout {\n"
        "    focus-ring {\n"
        f"{block}\n"
        "    }\n"
        "    border {\n"
        f"{block}\n"
        "    }\n"
        "}\n"
    )

    if OUTPUT_PATH.exists() and OUTPUT_PATH.read_text(encoding="utf-8") == kdl:
        return

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    tmp = OUTPUT_PATH.with_suffix(".kdl.tmp")
    tmp.write_text(kdl, encoding="utf-8")
    tmp.replace(OUTPUT_PATH)


if __name__ == "__main__":
    main()
