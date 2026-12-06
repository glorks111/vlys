class_name MenuBackground
extends Control
## Ana menü sahnesi (tamamı kodla, sinematik afiş düzeni):
##  gökyüzü shader'ı (kızıl ufuk, kayan sis) -> büyük kızıl ay + hale -> iki katman yıkık şehir
##  -> sisin içinden sola doğru yürüyen zombi sürüsü (3 derinlik) -> yer sisi
##  -> solda ay ışığıyla kenarı parlayan, tüfekli hayatta kalan silüeti -> küller/közler
##  -> vinyet + film greni. Sağ taraf menü sütunu için hafifçe karartılır.

const SHADER := preload("res://src/ui/main_menu/menu_fog.gdshader")
const OVERLAY := preload("res://src/ui/main_menu/menu_overlay.gdshader")
const HORIZON := 0.66
const ASH_COUNT := 70
const RIM := Color(1.0, 0.32, 0.18, 0.95)
const BODY := Color(0.018, 0.012, 0.016)

var _sky: ColorRect
var _city: Control
var _horde: Control
var _hero: Control
var _fx: Control
var _ash: Array = []        # {p, v, r, a, ember, w}
var _zombies: Array = []    # {x, row, speed, phase, k, lean, arm, tilt}
var _rng := RandomNumberGenerator.new()
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 4141
	_sky = ColorRect.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("horizon", HORIZON)
	mat.set_shader_parameter("sky_top", Color(0.035, 0.03, 0.04))
	mat.set_shader_parameter("sky_horizon", Color(0.42, 0.07, 0.05))
	mat.set_shader_parameter("toxic", Color(0.55, 0.1, 0.04))
	mat.set_shader_parameter("fog_color", Color(0.5, 0.36, 0.34))
	_sky.material = mat
	add_child(_sky)
	_city = _layer(_draw_city)
	_horde = _layer(_draw_horde)
	_hero = _layer(_draw_hero)
	_fx = _layer(_draw_fx)
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var om := ShaderMaterial.new()
	om.shader = OVERLAY
	overlay.material = om
	add_child(overlay)
	resized.connect(_city.queue_redraw)
	resized.connect(_hero.queue_redraw)
	for i in ASH_COUNT:
		_ash.append(_new_ash(true))
	# sürü: 3 sıra (0 = uzak, 2 = yakın)
	for row in 3:
		var n: int = [10, 8, 5][row]
		for i in n:
			_zombies.append({"x": _rng.randf_range(0.3, 1.15), "row": row, "speed": _rng.randf_range(0.004, 0.009) * (1.0 + row * 0.5),
				"phase": _rng.randf() * TAU, "k": _rng.randf_range(0.85, 1.15), "lean": _rng.randf_range(0.05, 0.35),
				"arm": _rng.randi_range(0, 2), "tilt": _rng.randf_range(-0.35, 0.35)})


func _layer(cb: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(cb)
	add_child(c)
	return c


func _new_ash(anywhere: bool) -> Dictionary:
	var s := size if size.x > 0.0 else Vector2(1280, 720)
	var ember := _rng.randf() < 0.3
	return {
		"p": Vector2(_rng.randf() * s.x, _rng.randf() * s.y if anywhere else s.y + 10.0),
		"v": Vector2(_rng.randf_range(-12.0, 20.0), -_rng.randf_range(12.0, 40.0)) * (1.2 if ember else 0.8),
		"r": _rng.randf_range(1.0, 2.6),
		"a": _rng.randf_range(0.25, 0.7),
		"ember": ember,
		"w": _rng.randf() * TAU,
	}


func _process(delta: float) -> void:
	_t += delta
	var s := size
	for i in _ash.size():
		var a: Dictionary = _ash[i]
		a["w"] += delta * 1.4
		a["p"] += (a["v"] + Vector2(sin(a["w"]) * 10.0, 0.0)) * delta
		if a["p"].y < -10.0 or a["p"].x > s.x + 10.0 or a["p"].x < -10.0:
			_ash[i] = _new_ash(false)
	for z in _zombies:
		z["x"] -= z["speed"] * delta
		z["phase"] += delta * (2.2 + z["speed"] * 90.0)
		if z["x"] < 0.28:   # kahramana ulaşmadan sisin içinde kaybolup sağdan yeniden gelir
			z["x"] = _rng.randf_range(1.05, 1.2)
	_horde.queue_redraw()
	_fx.queue_redraw()
	# kahraman: hafif nefes alma (yeniden çizim yok, yalnızca dönüşüm)
	_hero.pivot_offset = Vector2(s.x * 0.2, s.y)
	_hero.scale = Vector2(1.0, 1.0 + sin(_t * 1.6) * 0.004)


# ---------------- Statik: ay + şehir ----------------

func _draw_city() -> void:
	var s := size
	var hy := s.y * HORIZON
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	# büyük kızıl ay + katmanlı hale
	var moon := Vector2(s.x * 0.36, s.y * 0.3)
	var mr := s.y * 0.17
	for i in 10:
		_city.draw_circle(moon, mr * (1.15 + i * 0.22), Color(0.75, 0.16, 0.08, 0.035))
	_city.draw_circle(moon, mr, Color(0.78, 0.3, 0.2))
	_city.draw_circle(moon + Vector2(mr * 0.12, mr * 0.1), mr * 0.92, Color(0.7, 0.24, 0.16))
	for c in [Vector2(-0.3, -0.2), Vector2(0.25, 0.3), Vector2(0.35, -0.35), Vector2(-0.1, 0.45)]:
		_city.draw_circle(moon + c * mr, mr * 0.13, Color(0.6, 0.2, 0.14, 0.7))
	# ayın önünden geçen yumuşak bulut (uçları saydam)
	for i in 2:
		var y := moon.y + mr * (0.15 + i * 0.4)
		var x0 := moon.x - mr * 1.5 + i * 40.0
		var w := mr * 2.8
		var h := mr * 0.12
		var cl := Color(0.06, 0.03, 0.04, 0.6)
		var cz := Color(0.06, 0.03, 0.04, 0.0)
		_city.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x0 + w * 0.5, y - h * 0.5), Vector2(x0 + w * 0.5, y + h * 0.5)]), PackedColorArray([cz, cl, cl]))
		_city.draw_polygon(PackedVector2Array([Vector2(x0 + w, y), Vector2(x0 + w * 0.5, y + h * 0.5), Vector2(x0 + w * 0.5, y - h * 0.5)]), PackedColorArray([cz, cl, cl]))
	# iki katman yıkık bina: uzak (kızıl sisli) + yakın (koyu)
	for layer in 2:
		var col := Color(0.16, 0.06, 0.06) if layer == 0 else Color(0.06, 0.035, 0.04)
		var x := -20.0
		var base := hy + (0.0 if layer == 0 else 10.0)
		while x < s.x + 20.0:
			var w := rng.randf_range(50.0, 130.0) * (1.0 if layer == 0 else 1.35)
			var h := rng.randf_range(70.0, 230.0) * (0.75 if layer == 0 else 1.0)
			if rng.randf() < 0.2:
				h *= 0.35
			var pts := PackedVector2Array([Vector2(x, base)])
			pts.append(Vector2(x, base - h))
			var n := rng.randi_range(2, 5)
			for k in n:
				var px := x + w * float(k + 1) / float(n + 1)
				pts.append(Vector2(px, base - h + rng.randf_range(-6.0, 30.0)))
			pts.append(Vector2(x + w, base - h * rng.randf_range(0.6, 1.0)))
			pts.append(Vector2(x + w, base))
			_city.draw_colored_polygon(pts, col)
			if layer == 1:
				for k in rng.randi_range(0, 3):
					var wp := Vector2(x + rng.randf_range(8.0, w - 14.0), base - rng.randf_range(20.0, h * 0.8))
					var lit := rng.randf() < 0.25
					_city.draw_rect(Rect2(wp, Vector2(6, 8)), Color(0.95, 0.5, 0.18, 0.6) if lit else Color(0.02, 0.02, 0.02, 0.8))
				if rng.randf() < 0.45:   # çıkıntılı inşaat demirleri
					var top := Vector2(x + rng.randf_range(10.0, w - 10.0), base - h + 4.0)
					_city.draw_line(top, top + Vector2(rng.randf_range(-10, 10), -rng.randf_range(14, 34)), col, 2.0)
			x += w + rng.randf_range(-10.0, 18.0)
	# zemin
	_city.draw_rect(Rect2(0, hy + 10.0, s.x, s.y - hy), Color(0.03, 0.025, 0.028))


# ---------------- Sürü ----------------

func _draw_horde() -> void:
	var s := size
	var hy := s.y * HORIZON
	var row_y := [hy + 14.0, hy + s.y * 0.1, hy + s.y * 0.24]
	var row_k := [0.55, 0.85, 1.35]
	var row_col := [Color(0.2, 0.07, 0.07), Color(0.09, 0.04, 0.045), BODY]
	for row in 3:
		for z in _zombies:
			if z["row"] != row:
				continue
			var k: float = row_k[row] * z["k"] * s.y / 720.0
			_draw_shambler(Vector2(z["x"] * s.x, row_y[row]), k, z, row_col[row], row == 2)
		if row < 2:   # sıralar arası yer sisi
			var fy: float = row_y[row] + 6.0
			var fh := s.y * 0.14
			_horde.draw_polygon(PackedVector2Array([Vector2(0, fy - fh), Vector2(s.x, fy - fh), Vector2(s.x, fy + 8.0), Vector2(0, fy + 8.0)]),
				PackedColorArray([Color(0.3, 0.12, 0.1, 0.0), Color(0.3, 0.12, 0.1, 0.0), Color(0.22, 0.09, 0.08, 0.55), Color(0.22, 0.09, 0.08, 0.55)]))


## Topallayarak sola yürüyen zombi silüeti (ayak tabanı = p, yükseklik ~100*k)
func _draw_shambler(p: Vector2, k: float, z: Dictionary, col: Color, rim: bool) -> void:
	var ph: float = z["phase"]
	var lean: float = z["lean"]
	var step := sin(ph)
	var hip := p + Vector2(0, -46) * k
	var sh := p + Vector2(-lean * 26.0 - 2.0, -80.0 + absf(step) * 1.5) * k
	var head := sh + Vector2(-5.0, -11.0) * k + Vector2(z["tilt"] * 6.0, 0) * k
	var wl := 7.5 * k
	if rim:   # yakın sırada ay ışığı kenarı (sağ-üst)
		_shambler_shape(p + Vector2(2.2, -1.5) * k, hip + Vector2(2.2, -1.5) * k, sh + Vector2(2.2, -1.5) * k,
			head + Vector2(2.2, -1.5) * k, k, step, z, Color(RIM, 0.55), wl)
	_shambler_shape(p, hip, sh, head, k, step, z, col, wl)


func _shambler_shape(p: Vector2, hip: Vector2, sh: Vector2, head: Vector2, k: float, step: float, z: Dictionary, col: Color, wl: float) -> void:
	var ci := _horde
	# bacaklar (dizden kırık)
	var f1 := p + Vector2(-10.0 * step - 4.0, 0) * k
	var f2 := p + Vector2(9.0 * step + 3.0, 0) * k
	ci.draw_polyline(PackedVector2Array([hip, hip.lerp(f1, 0.5) + Vector2(-4, 0) * k, f1]), col, wl)
	ci.draw_polyline(PackedVector2Array([hip, hip.lerp(f2, 0.5) + Vector2(3, 0) * k, f2]), col, wl)
	# yırtık gövde
	var nrm := (sh - hip).orthogonal().normalized() * 10.0 * k
	ci.draw_colored_polygon(PackedVector2Array([hip - nrm * 1.1 + Vector2(0, 6) * k, hip + Vector2(-3, 9) * k, hip + nrm * 0.9 + Vector2(0, 5) * k,
		sh + nrm * 0.9, sh - nrm]), col)
	# baş (eğik) + boyun
	ci.draw_line(sh, head, col, 6.0 * k)
	ci.draw_circle(head, 8.0 * k, col)
	# kollar: öne uzanmış (sürü), biri sarkık veya kopuk
	var sway := sin(z["phase"] * 0.5) * 3.0
	var arm: int = z["arm"]
	ci.draw_polyline(PackedVector2Array([sh, sh + Vector2(-16, 2 + sway) * k, sh + Vector2(-32, 1 + sway) * k]), col, 5.5 * k)
	if arm == 0:
		ci.draw_polyline(PackedVector2Array([sh, sh + Vector2(-14, 8 - sway) * k, sh + Vector2(-29, 9 - sway) * k]), col, 5.5 * k)
	elif arm == 1:
		ci.draw_polyline(PackedVector2Array([sh, sh + Vector2(2, 16) * k, sh + Vector2(-2, 32) * k]), col, 5.5 * k)
	else:
		ci.draw_line(sh, sh + Vector2(-6, 13) * k, col, 6.0 * k)   # kopuk kol


# ---------------- Kahraman ----------------

## Solda, moloz yığınının üstünde duran tüfekli hayatta kalan (birim: boy 100, ayak tabanı = 0)
func _draw_hero() -> void:
	var s := size
	var k := s.y * 0.0062
	var feet := Vector2(s.x * 0.2, s.y * 0.93)
	var mound := PackedVector2Array([Vector2(feet.x - 52 * k, s.y + 2), Vector2(feet.x - 30 * k, feet.y + 2 * k), Vector2(feet.x - 8 * k, feet.y - 3 * k),
		Vector2(feet.x + 22 * k, feet.y + 1 * k), Vector2(feet.x + 48 * k, feet.y + 9 * k), Vector2(feet.x + 70 * k, s.y + 2)])
	# moloz yığını: kenar ışığı + gövde
	var rim_off := Vector2(-0.55, 0.4) * k
	_hero.draw_colored_polygon(mound, Color(RIM, 0.5))
	var m2 := mound.duplicate()
	for i in m2.size():
		m2[i] += Vector2(-0.4, 0.6) * k
	_hero.draw_colored_polygon(m2, BODY)
	# önce ay ışığı rengiyle, sonra biraz sola-aşağı kaydırılmış siyahla: sağ ve üst kenarlarda ince parlak hat kalır
	_hero_parts(feet, k, RIM)
	_hero_parts(feet + rim_off, k, BODY)


func _hero_parts(o: Vector2, k: float, col: Color) -> void:
	var ci := _hero
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
	var poly := func(arr: Array) -> void:
		var pts := PackedVector2Array()
		for v: Vector2 in arr:
			pts.append(P.call(v.x, v.y))
		ci.draw_colored_polygon(pts, col)
	# bacaklar + botlar (geniş duruş)
	poly.call([Vector2(-9, -50), Vector2(1, -50), Vector2(-9, -3), Vector2(-19, -3)])
	poly.call([Vector2(-1, -50), Vector2(9, -50), Vector2(16, -3), Vector2(6, -3)])
	poly.call([Vector2(-23, -7), Vector2(-8, -7), Vector2(-6, 0), Vector2(-25, 0)])
	poly.call([Vector2(4, -7), Vector2(18, -7), Vector2(23, 0), Vector2(3, 0)])
	# sırt çantası
	poly.call([Vector2(-20, -80), Vector2(-9, -83), Vector2(-8, -55), Vector2(-20, -53), Vector2(-24, -64)])
	# uzun, eteği yırtık palto
	poly.call([Vector2(-12, -85), Vector2(11, -85), Vector2(15, -60), Vector2(18, -38), Vector2(13, -33), Vector2(9, -38),
		Vector2(4, -32), Vector2(-1, -37), Vector2(-6, -31), Vector2(-11, -36), Vector2(-16, -32), Vector2(-19, -37), Vector2(-15, -60)])
	# rüzgârda savrulan atkı
	var flap := sin(_t * 2.2) * 1.5
	poly.call([Vector2(-5, -88), Vector2(5, -88), Vector2(-12, -85 + flap), Vector2(-27, -80 + flap * 1.5), Vector2(-17, -86)])
	# baş + şapka siperliği
	ci.draw_circle(P.call(1, -92), 7.5 * k, col)
	poly.call([Vector2(-7, -96), Vector2(6, -100), Vector2(10, -95), Vector2(17, -93), Vector2(7, -91), Vector2(-7, -91)])
	# kollar
	ci.draw_line(P.call(-6, -81), P.call(10, -64), col, 6.5 * k)
	ci.draw_line(P.call(8, -81), P.call(22, -67), col, 6.5 * k)
	ci.draw_circle(P.call(10, -64), 3.5 * k, col)
	ci.draw_circle(P.call(22, -67), 3.5 * k, col)
	# tüfek: dipçik, gövde, şarjör, namlu
	poly.call([Vector2(-1, -70), Vector2(8, -66), Vector2(6, -61), Vector2(-3, -64)])
	poly.call([Vector2(6, -68), Vector2(32, -64), Vector2(32, -59), Vector2(6, -62)])
	poly.call([Vector2(18, -61), Vector2(23, -61), Vector2(25, -52), Vector2(20, -52)])
	poly.call([Vector2(31, -63), Vector2(50, -61), Vector2(50, -59.5), Vector2(31, -60)])


# ---------------- Hareketli: küller / közler ----------------

func _draw_fx() -> void:
	for a in _ash:
		if a["ember"]:
			var flick := 0.6 + 0.4 * sin(_t * 9.0 + a["w"] * 3.0)
			_fx.draw_circle(a["p"], a["r"] * 2.6, Color(1.0, 0.35, 0.1, 0.08 * flick))
			_fx.draw_circle(a["p"], a["r"], Color(1.0, 0.55, 0.22, a["a"] * flick))
		else:
			_fx.draw_circle(a["p"], a["r"], Color(0.7, 0.66, 0.64, a["a"] * 0.45))
