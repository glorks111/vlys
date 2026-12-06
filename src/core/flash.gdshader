shader_type canvas_item;
render_mode blend_premul_alpha;
// Vurulma parlaması: atlastan (önçarpımlı renk) çizilen görseli beyaza karıştırır (EntityVisual.flash)
vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	t.rgb = to_srgb(max(t.rgb, vec3(0.0)));
	vec4 c = vec4(t.rgb * COLOR.rgb * COLOR.a, t.a * COLOR.a);
	COLOR = vec4(mix(c.rgb, vec3(c.a), 0.8), c.a);
}
