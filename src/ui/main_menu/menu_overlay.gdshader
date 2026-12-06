shader_type canvas_item;
// Menü üst katmanı: sinematik vinyet + sağdaki menü sütunu için hafif karartma + ince film greni
uniform float vignette = 0.8;
uniform float right_shade = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 c = UV - 0.5;
	float v = smoothstep(0.3, 0.9, length(c * vec2(1.0, 1.25))) * vignette;
	float shade = smoothstep(0.42, 0.75, UV.x) * right_shade;
	float grain = hash(floor(UV * vec2(640.0, 360.0)) + floor(TIME * 18.0) * 7.31);
	float a = clamp(v + shade * (1.0 - v) + (grain - 0.5) * 0.07, 0.0, 1.0);
	COLOR = vec4(0.0, 0.0, 0.0, a);
}
