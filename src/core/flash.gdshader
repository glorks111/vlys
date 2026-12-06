shader_type canvas_item;
// Vurulma parlaması: çizimi beyaza karıştırır (EntityVisual.flash)
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(c.rgb, vec3(1.0), 0.8), c.a);
}
