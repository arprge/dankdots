// Ported from dankdots Niri window-close shader (melting glass dissolve)
float melt_hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float melt_noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(melt_hash(i), melt_hash(i + vec2(1.0, 0.0)), u.x),
    mix(melt_hash(i + vec2(0.0, 1.0)), melt_hash(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float melt_height(vec2 px, vec2 size, float melt, float seed) {
  vec2 q = abs(px - 0.5 * size) - 0.5 * size + 16.0;
  float inside = -(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 16.0);
  float edge = clamp(inside / 160.0, 0.0, 1.0);
  vec2 np = px / 260.0 + seed * 37.0;
  float n = 0.65 * melt_noise(np) + 0.35 * melt_noise(np * 2.1 + 5.3);
  return 0.55 * sqrt(edge) + 0.45 * n - melt;
}

vec4 animation(vec2 g) {
  if (g.x < 0.0 || g.x > 1.0 || g.y < 0.0 || g.y > 1.0) {
    return vec4(0.0);
  }

  float p = umbriel_clamped_progress;
  float seed = fract(umbriel_random_seed.x);
  vec2 sz = umbriel_size;
  vec2 px = g * sz;

  float m = mix(-0.02, 1.15, p * (0.4 + 0.6 * p));
  float h = melt_height(px, sz, m, seed);
  if (h <= 0.0) {
    return vec4(0.0);
  }

  vec2 gh = vec2(
    melt_height(px + vec2(2.0, 0.0), sz, m, seed) - melt_height(px - vec2(2.0, 0.0), sz, m, seed),
    melt_height(px + vec2(0.0, 2.0), sz, m, seed) - melt_height(px - vec2(0.0, 2.0), sz, m, seed)
  ) * 0.25;

  float onset = smoothstep(0.0, 0.08, p);
  float thin = (1.0 - smoothstep(0.0, 0.3, h)) * onset;

  vec2 uv = g + gh * thin * 900.0 / sz;
  vec2 rad = vec2(onset * 2.0 + thin * 9.0) / sz;
  float rot = seed * 6.28318;
  vec4 color = umbriel_sample(clamp(uv, 0.0, 1.0));
  for (int i = 0; i < 8; i++) {
    float fi = float(i);
    float a = fi * 2.39996 + rot;
    color += umbriel_sample(clamp(uv + vec2(cos(a), sin(a)) * sqrt((fi + 0.5) / 8.0) * rad, 0.0, 1.0));
  }
  color /= 9.0;

  color.rgb *= 1.0 + 0.25 * exp(-h / 0.03) * onset;

  float edge = smoothstep(0.0, 0.08, h);
  float fade = 1.0 - smoothstep(0.92, 1.0, p);
  return color * mix(1.0, edge, onset) * mix(1.0, 0.6, thin) * fade;
}
