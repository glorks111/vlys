shader_type canvas_item;
// Prosedürel asfalt / beton zemin: doku dosyası gerektirmez.
// Koyu mat tonlar (#1e2024 - #26292e), ince tane, kir/yağ lekeleri, yer yer beton yamaları.

uniform vec4 color_a : source_color = vec4(0.118, 0.125, 0.141, 1.0); // #1e2024
uniform vec4 color_b : source_color = vec4(0.149, 0.161, 0.180, 1.0); // #26292e
uniform float stain_strength = 0.55;
uniform float tile_size = 0.0;      // >0: karo zemin (hastane / AVM)
uniform float checker = 0.0;        // karo satranç deseni gücü
uniform float grass = 0.0;          // orman: çimen lekeleri

varying vec2 world_pos;

void vertex() {
	world_pos = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = world_pos;
	float n = noise(p / 260.0) * 0.55 + noise(p / 70.0) * 0.3 + noise(p / 12.0) * 0.15;
	vec3 col = mix(color_a.rgb, color_b.rgb, n);
	// asfalt tanesi: iki ölçekli gren + parlak agrega taneleri + koyu gözenekler
	col += (hash(floor(p / 3.0)) - 0.5) * 0.03;
	col += (hash(floor(p / 1.5) + 7.0) - 0.5) * 0.018;
	float speck = step(0.985, hash(floor(p / 2.0) + 31.0));
	col += speck * 0.055;
	float pore = step(0.975, hash(floor(p / 2.5) + 91.0));
	col -= pore * 0.035;
	// büyük ölçekli aşınma: tekerlek izi gibi açık şeritler ve ışık/gölge dalgalanması
	col *= 0.94 + 0.12 * noise(p / 600.0 + 5.0);
	// soluk beton yamaları
	float slab = smoothstep(0.72, 0.8, noise(p / 420.0 + 3.7));
	col = mix(col, col * 1.1 + 0.012, slab * 0.7);
	// koyu yağ / kir lekeleri
	float s = smoothstep(0.64, 0.78, noise(p / 150.0 + 17.0)) * (0.6 + 0.4 * noise(p / 25.0));
	col = mix(col, col * 0.55, s * stain_strength);
	if (tile_size > 0.0) {
		vec2 cell = floor(p / tile_size);
		vec2 f = fract(p / tile_size);
		float cb = mod(cell.x + cell.y, 2.0);
		col *= 1.0 + (cb - 0.5) * checker;
		col *= 1.0 + (hash(cell) - 0.5) * 0.06;
		float grout = 1.0 - step(0.035, f.x) * step(0.035, f.y);
		col = mix(col, col * 0.55, grout * 0.8);
	}
	if (grass > 0.0) {
		float g = smoothstep(0.45, 0.7, noise(p / 180.0 + 9.0)) * (0.6 + 0.4 * noise(p / 9.0));
		col = mix(col, vec3(0.16, 0.24, 0.1) * (0.7 + 0.5 * noise(p / 5.0)), g * grass);
		float dirt = smoothstep(0.62, 0.75, noise(p / 300.0 + 31.0));
		col = mix(col, vec3(0.2, 0.15, 0.1), dirt * 0.6 * grass);
	}
	// arena kenarlarında ortam gölgesi (barikatların dibi kararır)
	vec2 e = min(UV, 1.0 - UV) * 18.0;
	float ao = clamp(min(e.x, e.y), 0.0, 1.0);
	col *= mix(0.62, 1.0, smoothstep(0.0, 1.0, ao));
	COLOR = vec4(col, 1.0);
}
