shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dir = uv - vec2(0.5);
	float dist = length(dir);

	// Subtle radial warp when Chronos Slow-Motion is active
	vec2 warped_uv = uv - dir * (dist * 0.035 * intensity);
	warped_uv = clamp(warped_uv, vec2(0.0), vec2(1.0));

	vec3 base_col = texture(screen_texture, warped_uv).rgb;
	vec3 chronos_col = base_col * vec3(0.68, 0.88, 1.28) + vec3(0.02, 0.05, 0.14);
	// Slight cyan/violet edge rim glow
	float edge = smoothstep(0.35, 0.75, dist);
	chronos_col += vec3(0.0, 0.22, 0.35) * edge * 0.65;

	COLOR = vec4(mix(base_col, chronos_col, intensity), 1.0);
}
