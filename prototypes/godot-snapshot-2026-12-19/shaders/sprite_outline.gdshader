shader_type canvas_item;
render_mode unshaded;

uniform vec4 outline_color : source_color = vec4(1.0);
uniform float outline_width = 16.0;

void fragment() {
	vec2 d = TEXTURE_PIXEL_SIZE * outline_width;
	float center = texture(TEXTURE, UV).a;
	float nearby = 0.0;
	nearby = max(nearby, texture(TEXTURE, UV + vec2(d.x, 0.0)).a);
	nearby = max(nearby, texture(TEXTURE, UV - vec2(d.x, 0.0)).a);
	nearby = max(nearby, texture(TEXTURE, UV + vec2(0.0, d.y)).a);
	nearby = max(nearby, texture(TEXTURE, UV - vec2(0.0, d.y)).a);
	nearby = max(nearby, texture(TEXTURE, UV + d * 0.707).a);
	nearby = max(nearby, texture(TEXTURE, UV - d * 0.707).a);
	nearby = max(nearby, texture(TEXTURE, UV + vec2(d.x, -d.y) * 0.707).a);
	nearby = max(nearby, texture(TEXTURE, UV + vec2(-d.x, d.y) * 0.707).a);
	float edge = max(0.0, nearby - center);
	COLOR = vec4(outline_color.rgb, outline_color.a * edge);
}
