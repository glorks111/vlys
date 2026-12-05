shader_type canvas_item;
// Gece: oyuncunun etrafında yumuşak kenarlı fener ışığı, gerisi lacivert karanlık.

uniform vec2 center = vec2(640.0, 360.0);
uniform float radius = 420.0;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform float strength = 1.0;

void fragment() {
	vec2 p = UV * rect_size;
	float d = distance(p, center);
	float flicker = 1.0 + 0.015 * sin(TIME * 13.0) + 0.01 * sin(TIME * 31.0);
	float r = radius * flicker;
	float dark = smoothstep(r * 0.45, r, d);
	float a = mix(0.18, 0.93, dark) * strength;
	COLOR = vec4(0.015, 0.025, 0.06, a);
}
