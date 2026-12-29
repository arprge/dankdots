// Barrel-lens + chromatic aberration (toned down from dankdots Niri window-open)
vec4 animation(vec2 uv_in) {
  float p = umbriel_clamped_progress;
  if (p <= 0.0) {
    return vec4(0.0);
  }

  float inv = 1.0 - p;
  vec2 c = (uv_in - 0.5) / (1.0 - 0.04 * inv);
  c *= 1.0 - (0.22 * inv) * dot(c, c);

  vec2 uv = c + 0.5;
  if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
    return vec4(0.0);
  }

  vec4 g = umbriel_sample(uv);
  float fade = smoothstep(0.0, 0.4, p);

  vec2 ca = c * (inv * 0.008);
  float r = umbriel_sample(clamp(uv + ca, 0.0, 1.0)).r;
  float b = umbriel_sample(clamp(uv - ca, 0.0, 1.0)).b;
  return vec4(r, g.g, b, g.a) * fade;
}
