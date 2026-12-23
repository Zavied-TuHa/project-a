shader_type canvas_item;

uniform vec4 tint_primary : source_color = vec4(0.0, 0.94, 1.0, 0.55);
uniform vec4 tint_secondary : source_color = vec4(1.0, 0.16, 0.52, 0.45);

void fragment() {
	vec2 uv = UV;
	// Animated neon shimmer wave across the puddle
	float wave = sin(uv.x * 24.0 + TIME * 4.5) * 0.5 + 0.5;
	// Periodic expanding raindrop ripple rings
	float t1 = fract(TIME * 0.9);
	float d1 = abs(length((uv - vec2(0.32, 0.5)) * vec2(3.2, 1.0)) - t1 * 0.85);
	float ripple1 = smoothstep(0.08, 0.0, d1) * (1.0 - t1);

	float t2 = fract(TIME * 0.9 + 0.5);
	float d2 = abs(length((uv - vec2(0.72, 0.5)) * vec2(3.2, 1.0)) - t2 * 0.85);
	float ripple2 = smoothstep(0.08, 0.0, d2) * (1.0 - t2);

	vec4 col = mix(tint_primary, tint_secondary, wave * 0.65);
	col.rgb += vec3(0.45, 0.6, 0.7) * (ripple1 + ripple2);
	// Soft elliptical puddle alpha mask
	float edge = smoothstep(0.5, 0.35, length((uv - vec2(0.5)) * vec2(1.0, 1.4)));
	COLOR = vec4(col.rgb, col.a * edge);
}
