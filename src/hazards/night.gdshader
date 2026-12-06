shader_type canvas_item;
// Gece: oyuncunun etrafında yumuşak kenarlı fener ışığı, gerisi lacivert karanlık.

uniform vec2 center = vec2(640.0, 360.0);
uniform float radius = 420.0;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform float strength = 1.0;
uniform vec4 lights[8];        // xy: ekran konumu, z: yarıçap (elektrik kesintisinde sokak lambaları)
uniform int light_count = 0;
uniform vec3 tint = vec3(0.015, 0.025, 0.06);

void fragment() {
	vec2 p = UV * rect_size;
	float d = distance(p, center);
	float flicker = 1.0 + 0.015 * sin(TIME * 13.0) + 0.01 * sin(TIME * 31.0);
	float r = radius * flicker;
	float dark = smoothstep(r * 0.45, r, d);
	for (int i = 0; i < 8; i++) {
		if (i >= light_count) break;
		float ld = distance(p, lights[i].xy);
		dark = min(dark, smoothstep(lights[i].z * 0.35, lights[i].z, ld));
	}
	float a = mix(0.18, 0.93, dark) * strength;
	COLOR = vec4(tint, a);
}
