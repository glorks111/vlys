shader_type canvas_item;
render_mode blend_premul_alpha;
// Atlas (önçarpımlı renk) sprite'ları. Viewport dokusu doğrusal uzayda okunduğu için sRGB'ye
// geri çevrilir (aksi halde renkler koyulaşıyor); modulate alfası da önçarpılır.
vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	t.rgb = to_srgb(max(t.rgb, vec3(0.0)));
	COLOR = vec4(t.rgb * COLOR.rgb * COLOR.a, t.a * COLOR.a);
}
