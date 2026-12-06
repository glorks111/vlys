shader_type canvas_item;
render_mode blend_premul_alpha;
// Atlas (önçarpımlı renk) sprite'ları: modulate alfası da önçarpılır
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(t.rgb * COLOR.rgb * COLOR.a, t.a * COLOR.a);
}
