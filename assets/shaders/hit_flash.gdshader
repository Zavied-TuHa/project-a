shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outline_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.35, 0.95, 1.0, 0.85);
uniform float brightness_boost : hint_range(0.5, 2.0) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (tex.a < 0.05 && outline_amount > 0.01) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a = 0.0;
		a = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a = max(a, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		if (a > 0.25) {
			COLOR = vec4(outline_color.rgb, outline_color.a * outline_amount);
		} else {
			COLOR = vec4(0.0);
		}
	} else {
		vec3 base_rgb = tex.rgb * brightness_boost;
		vec3 rgb = mix(base_rgb, flash_color.rgb, flash_amount);
		COLOR = vec4(rgb, tex.a);
	}
}
