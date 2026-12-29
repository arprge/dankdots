// ========== OKLCH Border ==========

const vec3 PAL_SOURCE    = vec3({{colors.source_color.dark.red}}.0, {{colors.source_color.dark.green}}.0, {{colors.source_color.dark.blue}}.0) / 255.0;
const vec3 PAL_PRIMARY   = vec3({{colors.primary.dark.red}}.0,      {{colors.primary.dark.green}}.0,      {{colors.primary.dark.blue}}.0) / 255.0;
const vec3 PAL_SECONDARY = vec3({{colors.secondary.dark.red}}.0,    {{colors.secondary.dark.green}}.0,    {{colors.secondary.dark.blue}}.0) / 255.0;
const vec3 PAL_TERTIARY  = vec3({{colors.tertiary.dark.red}}.0,     {{colors.tertiary.dark.green}}.0,     {{colors.tertiary.dark.blue}}.0) / 255.0;

const float ACTIVE_L_FROM = 0.35;
const float ACTIVE_L_TO   = 0.28;
const float GREY_L_FROM   = 0.355;
const float GREY_L_TO     = 0.28;

const float ACTIVE_C1_SCALE = 0.52;
const float ACTIVE_C2_SCALE = 0.42;
const float ACTIVE_C1_MAX   = 0.055;
const float ACTIVE_C2_MAX   = 0.045;

const float MIN_HUE_ARC = 65.0;
const float MAX_HUE_ARC = 95.0;

float srgb_to_lin_ch(float c) {
  return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

float lin_to_srgb_ch(float c) {
  c = clamp(c, 0.0, 1.0);
  return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055;
}

float cbrt_signed(float x) {
  return x < 0.0 ? -pow(-x, 1.0 / 3.0) : pow(x, 1.0 / 3.0);
}

vec3 srgb_to_oklch(vec3 srgb) {
  float r = srgb_to_lin_ch(srgb.r);
  float g = srgb_to_lin_ch(srgb.g);
  float b = srgb_to_lin_ch(srgb.b);

  float l = cbrt_signed(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  float m = cbrt_signed(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  float s = cbrt_signed(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);

  float L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
  float a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
  float B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;

  float C = length(vec2(a, B));
  float H = mod(degrees(atan(B, a)), 360.0);
  return vec3(L, C, H);
}

vec3 oklch_to_lin_rgb(float L, float C, float cos_h, float sin_h) {
  float a = C * cos_h;
  float B = C * sin_h;

  float l_ = L + 0.3963377774 * a + 0.2158037573 * B;
  float m_ = L - 0.1055613458 * a - 0.0638541728 * B;
  float s_ = L - 0.0894841775 * a - 1.2914855480 * B;

  float l = l_ * l_ * l_;
  float m = m_ * m_ * m_;
  float s = s_ * s_ * s_;

  return vec3(
    +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
  );
}

vec3 oklch_to_srgb(float L, float C, float H_deg) {
  float hr = radians(H_deg);
  float ch = cos(hr);
  float sh = sin(hr);
  vec3 rgb = oklch_to_lin_rgb(L, C, ch, sh);

  if (min(rgb.r, min(rgb.g, rgb.b)) < -1e-5 || max(rgb.r, max(rgb.g, rgb.b)) > 1.0 + 1e-5) {
    float lo = 0.0;
    float hi = C;
    for (int i = 0; i < 12; i++) {
      float mid = 0.5 * (lo + hi);
      vec3 test = oklch_to_lin_rgb(L, mid, ch, sh);
      if (min(test.r, min(test.g, test.b)) >= -1e-5 && max(test.r, max(test.g, test.b)) <= 1.0 + 1e-5) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    rgb = oklch_to_lin_rgb(L, lo, ch, sh);
  }

  return vec3(lin_to_srgb_ch(rgb.r), lin_to_srgb_ch(rgb.g), lin_to_srgb_ch(rgb.b));
}

vec4 border(vec2 uv) {
  vec4 native = umbriel_sample(uv);
  if (native.a <= 0.001) {
    return vec4(0.0);
  }

  vec3 src = srgb_to_oklch(PAL_SOURCE);
  vec3 pri = srgb_to_oklch(PAL_PRIMARY);
  vec3 sec = srgb_to_oklch(PAL_SECONDARY);
  vec3 ter = srgb_to_oklch(PAL_TERTIARY);

  float wall_c = max(src.y, pri.y);
  float from_h = pri.y >= 0.012 ? pri.z : src.z;

  float to_h;
  float target_c;
  if (ter.y >= 0.015) {
    to_h = ter.z;
    target_c = ter.y;
  } else if (sec.y >= 0.010) {
    to_h = sec.z;
    target_c = sec.y;
  } else {
    to_h = mod(from_h + MIN_HUE_ARC, 360.0);
    target_c = wall_c;
  }

  float hue_delta = mod(to_h - from_h + 180.0, 360.0) - 180.0;
  float dir = hue_delta >= 0.0 ? 1.0 : -1.0;
  float arc = clamp(abs(hue_delta), MIN_HUE_ARC, MAX_HUE_ARC);
  to_h = mod(from_h + dir * arc, 360.0);

  if (from_h >= 190.0 && from_h <= 275.0 && to_h > 275.0 && to_h <= 335.0) {
    to_h = mod(from_h - arc, 360.0);
  }

  float from_l, to_l, from_c, to_c;
  if (wall_c < 0.022 && ter.y < 0.035) {
    from_c = min(wall_c * 0.60, 0.014);
    to_c   = min(max(target_c, wall_c) * 0.55, 0.018);
    from_l = GREY_L_FROM;
    to_l   = GREY_L_TO;
  } else {
    from_c = clamp(wall_c * ACTIVE_C1_SCALE, 0.018, ACTIVE_C1_MAX);
    to_c   = clamp(max(target_c, wall_c) * ACTIVE_C2_SCALE, 0.024, ACTIVE_C2_MAX);
    from_l = ACTIVE_L_FROM;
    to_l   = ACTIVE_L_TO;
  }

  float t = clamp(0.5 * (uv.x + (1.0 - uv.y)), 0.0, 1.0);
  float dh = mod(to_h - from_h + 180.0, 360.0) - 180.0;
  float L = mix(from_l, to_l, t);
  float C = mix(from_c, to_c, t);
  float H = mod(from_h + dh * t, 360.0);

  vec3 col = oklch_to_srgb(L, C, H);
  return vec4(col * native.a, native.a);
}
