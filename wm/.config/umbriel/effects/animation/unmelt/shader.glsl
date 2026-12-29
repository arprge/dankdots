// Clean, lightweight popin tuned to pair smoothly with melt (1 texture sample, no loops/noise)
vec4 animation(vec2 uv_in) {
  float p = umbriel_clamped_progress;
  if (p <= 0.0) {
    return vec4(0.0);
  }

  float inv = 1.0 - p;
  float ease = inv * inv * (3.0 - 2.0 * inv);

  // Gentle centered scale-in (0.86 -> 1.0)
  float scale = mix(1.0, 0.86, ease);
  vec2 uv = (uv_in - 0.5) / scale + 0.5;
  if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
    return vec4(0.0);
  }

  vec4 color = umbriel_sample(uv);

  // Subtle glass-soft fade that settles crisp and clear with melt's tone
  float fade = smoothstep(0.0, 0.5, p);
  return color * fade;
}
