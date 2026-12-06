shader_type canvas_item;
// Logo harf dolgusu: dikey metalik kırmızı gradyan + parlak şerit + ince aşınma (grit)
uniform float y0 = 0.0;
uniform float y1 = 100.0;
uniform vec4 c_top : source_color = vec4(1.0, 0.45, 0.32, 1.0);
uniform vec4 c_mid : source_color = vec4(0.78, 0.13, 0.1, 1.0);
uniform vec4 c_bot : source_color = vec4(0.28, 0.03, 0.04, 1.0);
varying vec2 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() { lp = VERTEX; }

void fragment() {
	float a = texture(TEXTURE, UV).a * COLOR.a;
	float t = clamp((lp.y - y0) / max(y1 - y0, 1.0), 0.0, 1.0);
	vec3 col = t < 0.45 ? mix(c_top.rgb, c_mid.rgb, t / 0.45) : mix(c_mid.rgb, c_bot.rgb, (t - 0.45) / 0.55);
	// metal parlaması: üst-orta ince açık şerit
	col += vec3(1.0, 0.75, 0.6) * 0.35 * exp(-pow((t - 0.3) * 18.0, 2.0));
	// aşınma: küçük koyu lekeler ve ince çizikler
	float n = noise(lp * 0.09) * 0.6 + noise(lp * 0.35) * 0.4;
	col *= 1.0 - smoothstep(0.62, 0.8, n) * 0.55;
	float scratch = smoothstep(0.985, 1.0, noise(vec2(lp.x * 0.02 + lp.y * 0.11, lp.y * 0.6)));
	col = mix(col, vec3(0.12, 0.02, 0.02), scratch * 0.7);
	COLOR = vec4(col, a);
}
