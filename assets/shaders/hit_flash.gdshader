// Sprite'lara geçildiğinde vuruş anında beyaz yanıp sönme için.
// Kullanım: Sprite2D > Material > ShaderMaterial > bu shader. "flash" 0..1 arası tween'lenir.
shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 c = COLOR;
	COLOR = vec4(mix(c.rgb, flash_color.rgb, flash), c.a);
}
