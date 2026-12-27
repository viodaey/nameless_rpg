shader_type canvas_item;
// Small glints that drift with the current. Snapped to whole pixels, so it stays pixel art.
uniform vec4 glint : source_color = vec4(0.6, 0.8, 0.9, 1.0);
uniform vec2 flow = vec2(6.0, 0.0);
uniform vec2 size = vec2(1024.0, 512.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV * size);
	float row = floor(px.y / 3.0);
	float x = px.x - floor(TIME * flow.x * (0.6 + 0.8 * hash(vec2(row, 3.0))));
	float len = 14.0;
	vec2 cell = vec2(floor(x / len), row);
	float on = step(0.955, hash(cell)) * step(mod(px.y, 3.0), 0.5);
	float part = mod(x, len);
	on *= step(2.0, part) * step(part, 4.0 + 7.0 * hash(cell + 7.0));
	float blink = 0.5 + 0.5 * sin(TIME * 1.5 + hash(cell + 3.0) * 6.28);
	COLOR = vec4(glint.rgb, texture(TEXTURE, UV).a * on * floor(blink * 3.0 + 0.5) / 3.0 * 0.8);
}
