shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float scanline_intensity : hint_range(0.0, 0.5) = 0.12;
uniform float aberration_amount : hint_range(0.0, 0.025) = 0.0012;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float rewind_intensity : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// VHS tracking horizontal jitter during Rewind
	if (rewind_intensity > 0.01) {
		float band = floor(uv.y * 45.0);
		float jitter = (rand(vec2(band, floor(TIME * 30.0))) - 0.5) * 0.045 * rewind_intensity;
		uv.x = clamp(uv.x + jitter, 0.0, 1.0);
	}

	float ab = aberration_amount + rewind_intensity * 0.012;
	float r = texture(screen_texture, vec2(clamp(uv.x + ab, 0.0, 1.0), uv.y)).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, vec2(clamp(uv.x - ab, 0.0, 1.0), uv.y)).b;
	vec3 col = vec3(r, g, b);

	// Crisp CRT scanlines (360 lines)
	float scan = sin(uv.y * 360.0 * 3.14159265) * 0.5 + 0.5;
	col *= 1.0 - (scanline_intensity * (1.0 - scan));

	// VHS white static tracking lines during Rewind
	if (rewind_intensity > 0.01) {
		float noise = rand(vec2(floor(uv.x * 160.0), floor(uv.y * 180.0 + TIME * 80.0)));
		float bar = step(0.92, sin(uv.y * 28.0 - TIME * 42.0) * 0.5 + 0.5);
		col = mix(col, vec3(0.85, 0.95, 1.0), (bar * 0.35 + noise * 0.22) * rewind_intensity);
	}

	// Soft Neo-Noir corner vignette
	vec2 centered = uv - 0.5;
	float vig = 1.0 - dot(centered, centered) * vignette_strength * 2.2;
	col *= clamp(vig, 0.45, 1.0);

	COLOR = vec4(col, 1.0);
}
