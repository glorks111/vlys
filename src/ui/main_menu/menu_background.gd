class_name MenuBackground
extends Control
## Ana menü arka planı (tamamı kodla):
## sisli gökyüzü shader'ı + kızıl ay + yıkık şehir silüeti + ufukta yürüyen zombi silüetleri
## + havada uçuşan küller ve köz parçaları.

const SHADER := preload("res://src/ui/main_menu/menu_fog.gdshader")
const HORIZON := 0.62
const ASH_COUNT := 90

var _sky: ColorRect
var _city: Control
var _fx: Control
var _ash: Array = []        # {p, v, r, a, ember}
var _walkers: Array = []    # {x, speed, scale, phase, dir}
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
	_sky.material = mat
	add_child(_sky)
	_city = Control.new()
	_city.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_city.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_city.draw.connect(_draw_city)
	add_child(_city)
	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	resized.connect(_city.queue_redraw)
	for i in ASH_COUNT:
		_ash.append(_new_ash(true))
	for i in 7:
		_walkers.append({"x": _rng.randf(), "speed": _rng.randf_range(0.006, 0.016), "scale": _rng.randf_range(0.6, 1.15),
			"phase": _rng.randf() * TAU, "dir": 1.0 if _rng.randf() < 0.5 else -1.0, "lean": _rng.randf_range(-0.2, 0.25)})


func _new_ash(anywhere: bool) -> Dictionary:
	var s := size if size.x > 0.0 else Vector2(1280, 720)
	var ember := _rng.randf() < 0.18
	return {
		"p": Vector2(_rng.randf() * s.x, _rng.randf() * s.y if anywhere else -10.0),
		"v": Vector2(_rng.randf_range(10.0, 40.0), _rng.randf_range(14.0, 45.0)) * (0.7 if ember else 1.0),
		"r": _rng.randf_range(1.0, 2.8) * (0.8 if ember else 1.0),
		"a": _rng.randf_range(0.25, 0.7),
		"ember": ember,
		"w": _rng.randf() * TAU,
	}


func _process(delta: float) -> void:
	_t += delta
	var s := size
	for i in _ash.size():
		var a: Dictionary = _ash[i]
		a["w"] += delta * 1.6
		a["p"] += (a["v"] + Vector2(sin(a["w"]) * 14.0, 0.0)) * delta
		if a["p"].y > s.y + 10.0 or a["p"].x > s.x + 10.0:
			_ash[i] = _new_ash(false)
			_ash[i]["p"].x = _rng.randf() * s.x - s.x * 0.2
	for w in _walkers:
		w["x"] += w["speed"] * w["dir"] * delta
		w["phase"] += delta * (2.5 + w["speed"] * 60.0)
		if w["x"] > 1.08:
			w["x"] = -0.08
		elif w["x"] < -0.08:
			w["x"] = 1.08
	_fx.queue_redraw()


# ---------------- Statik: ay + şehir silüeti ----------------

func _draw_city() -> void:
	var s := size
	var hy := s.y * HORIZON
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	# kızıl ay (sisin arkasında)
	var moon := Vector2(s.x * 0.2, s.y * 0.2)
	for i in 6:
		_city.draw_circle(moon, 70.0 + i * 26.0, Color(0.7, 0.25, 0.15, 0.035))
	_city.draw_circle(moon, 62.0, Color(0.72, 0.36, 0.26, 0.85))
	_city.draw_circle(moon + Vector2(-16, -10), 12.0, Color(0.6, 0.28, 0.2, 0.6))
	_city.draw_circle(moon + Vector2(18, 16), 8.0, Color(0.6, 0.28, 0.2, 0.6))
	# iki katman yıkık bina: uzak (açık) + yakın (koyu)
	for layer in 2:
		var col := Color(0.11, 0.09, 0.1) if layer == 0 else Color(0.055, 0.05, 0.055)
		var x := -20.0
		var base := hy + (0.0 if layer == 0 else 6.0)
		while x < s.x + 20.0:
			var w := rng.randf_range(50.0, 130.0) * (1.0 if layer == 0 else 1.3)
			var h := rng.randf_range(60.0, 210.0) * (0.75 if layer == 0 else 1.0)
			if rng.randf() < 0.18:
				h *= 0.35
			var pts := PackedVector2Array([Vector2(x, base)])
			pts.append(Vector2(x, base - h))
			# kırık çatı: zikzak
			var n := rng.randi_range(2, 5)
			for k in n:
				var px := x + w * float(k + 1) / float(n + 1)
				pts.append(Vector2(px, base - h + rng.randf_range(-6.0, 28.0)))
			pts.append(Vector2(x + w, base - h * rng.randf_range(0.6, 1.0)))
			pts.append(Vector2(x + w, base))
			_city.draw_colored_polygon(pts, col)
			# yakın katmanda birkaç titrek pencere ve çıkıntılı demirler
			if layer == 1:
				for k in rng.randi_range(0, 3):
					var wp := Vector2(x + rng.randf_range(8.0, w - 14.0), base - rng.randf_range(20.0, h * 0.8))
					var lit := rng.randf() < 0.35
					_city.draw_rect(Rect2(wp, Vector2(7, 9)), Color(0.85, 0.55, 0.2, 0.55) if lit else Color(0.02, 0.02, 0.02, 0.8))
				if rng.randf() < 0.4:
					var top := Vector2(x + rng.randf_range(10.0, w - 10.0), base - h + 4.0)
					_city.draw_line(top, top + Vector2(rng.randf_range(-8, 8), -rng.randf_range(14, 30)), col, 2.0)
			x += w + rng.randf_range(-10.0, 18.0)
	# zemin: çatlak asfalt çizgisi + molozlar
	_city.draw_rect(Rect2(0, hy + 6.0, s.x, s.y - hy), Color(0.045, 0.045, 0.05))
	for i in 40:
		var p := Vector2(rng.randf() * s.x, hy + 10.0 + rng.randf() * (s.y - hy) * 0.5)
		_city.draw_circle(p, rng.randf_range(1.5, 5.0), Color(0.09, 0.09, 0.1))
	# terk edilmiş araba silüeti (sol önde)
	var cx := s.x * 0.08
	var cy := hy + 40.0
	_city.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy), Vector2(cx + 30, cy - 26), Vector2(cx + 110, cy - 28),
		Vector2(cx + 150, cy - 6), Vector2(cx + 160, cy + 10), Vector2(cx - 6, cy + 12)]), Color(0.03, 0.03, 0.035))
	_city.draw_circle(Vector2(cx + 30, cy + 12), 13.0, Color(0.02, 0.02, 0.02))
	_city.draw_circle(Vector2(cx + 125, cy + 12), 13.0, Color(0.02, 0.02, 0.02))


# ---------------- Hareketli: zombi silüetleri + küller ----------------

func _draw_fx() -> void:
	var s := size
	var hy := s.y * HORIZON + 8.0
	for w in _walkers:
		_draw_walker(Vector2(w["x"] * s.x, hy), w["scale"], w["phase"], w["dir"], w["lean"])
	for a in _ash:
		if a["ember"]:
			var flick := 0.6 + 0.4 * sin(_t * 9.0 + a["w"] * 3.0)
			_fx.draw_circle(a["p"], a["r"] * 2.4, Color(1.0, 0.4, 0.1, 0.08 * flick))
			_fx.draw_circle(a["p"], a["r"], Color(1.0, 0.55, 0.2, a["a"] * flick))
		else:
			_fx.draw_circle(a["p"], a["r"], Color(0.75, 0.73, 0.7, a["a"] * 0.6))


## Topallayan zombi silüeti (ayak tabanı = p)
func _draw_walker(p: Vector2, k: float, ph: float, dir: float, lean: float) -> void:
	var col := Color(0.04, 0.035, 0.04)
	var step := sin(ph)
	var body_top := p + Vector2(dir * (8.0 + lean * 20.0), -52.0) * k
	var hip := p + Vector2(0, -24.0) * k
	_fx.draw_line(hip, p + Vector2(step * 9.0, 0) * k, col, 5.0 * k, true)
	_fx.draw_line(hip, p + Vector2(-step * 7.0, 0) * k, col, 5.0 * k, true)
	_fx.draw_line(hip, body_top, col, 10.0 * k, true)
	_fx.draw_circle(body_top + Vector2(dir * 4.0, -7.0) * k, 6.5 * k, col)
	# öne uzanmış kollar
	var sh := body_top + Vector2(0, 5.0) * k
	_fx.draw_line(sh, sh + Vector2(dir * 20.0, 3.0 + step * 2.0) * k, col, 3.5 * k, true)
	_fx.draw_line(sh, sh + Vector2(dir * 17.0, 8.0 - step * 2.0) * k, col, 3.5 * k, true)
