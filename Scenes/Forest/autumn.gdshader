shader_type canvas_item;
// Turns green leaves orange, one tree more than the other. Trunks and grass-coloured shadows keep their colour.
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float green = clamp((c.g - c.r) * 9.0, 0.0, 1.0);
	float spot = 0.5 + 0.5 * sin(at.x * 0.021 + sin(at.y * 0.017) * 2.0) * cos(at.y * 0.019);
	float light = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 leaf = mix(vec3(1.75, 0.72, 0.22), vec3(1.55, 1.15, 0.3), spot) * (light * 2.3 + 0.09);
	COLOR = vec4(mix(c.rgb, leaf, green * (0.55 + 0.4 * spot)), c.a) * COLOR;
}
