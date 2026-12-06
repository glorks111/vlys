shader_type canvas_item;
// Ana menü atmosferi: koyu gri gökyüzü, pas kırmızısı ufuk, kayan sis katmanları, zehir yeşili parıltı.

uniform vec4 sky_top : source_color = vec4(0.06, 0.06, 0.07, 1.0);
uniform vec4 sky_horizon : source_color = vec4(0.32, 0.11, 0.08, 1.0);
uniform vec4 fog_color : source_color = vec4(0.42, 0.44, 0.42, 1.0);
uniform vec4 toxic : source_color = vec4(0.45, 0.85, 0.2, 1.0);
uniform float horizon = 0.62;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	// gökyüzü: üst koyu, ufukta pas kırmızısı
	float h = smoothstep(0.0, horizon, uv.y);
	vec3 col = mix(sky_top.rgb, sky_horizon.rgb, pow(h, 2.2));
	// ufkun altı: zemin, koyu
	col = mix(col, vec3(0.05, 0.05, 0.055), smoothstep(horizon - 0.01, horizon + 0.08, uv.y));
	// zehirli yeşil parıltı (uzaktaki sızıntı)
	float glow = exp(-pow((uv.x - 0.78) * 3.0, 2.0)) * smoothstep(horizon - 0.25, horizon, uv.y) * smoothstep(horizon + 0.1, horizon, uv.y);
	col += toxic.rgb * glow * (0.18 + 0.04 * sin(t * 1.7));
	// kayan sis katmanları
	vec2 p = uv * vec2(3.0, 6.0);
	float f1 = fbm(p + vec2(t * 0.025, 0.0));
	float f2 = fbm(p * 1.7 + vec2(-t * 0.04, t * 0.01) + 5.0);
	float fog_mask = smoothstep(0.25, 1.0, uv.y) * 0.9 + 0.1;
	float fog = smoothstep(0.35, 0.85, f1 * 0.6 + f2 * 0.5) * fog_mask;
	col = mix(col, fog_color.rgb * 0.55, fog * 0.45);
	// vinyet
	vec2 c = uv - 0.5;
	col *= 1.0 - dot(c, c) * 1.1;
	COLOR = vec4(col, 1.0);
}
