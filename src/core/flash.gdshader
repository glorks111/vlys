shader_type canvas_item;
render_mode blend_premul_alpha;
// Vurulma parlaması: atlastan (önçarpımlı renk) çizilen görseli beyaza karıştırır (EntityVisual.flash)
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec4 c = vec4(t.rgb * COLOR.rgb * COLOR.a, t.a * COLOR.a);
	COLOR = vec4(mix(c.rgb, vec3(c.a), 0.8), c.a);
}
