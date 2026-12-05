@tool
class_name ZombieVisual
extends EntityVisual
## Zombi türleri (kodla çizilen yer tutucular; sağa bakar, set_facing ile aynalanır).
## Tasarım birimi: radius 20 (ayaklar y≈+19, kafa tepesi y≈-28). Gerçek boyut radius ile ölçeklenir.
## Performans: animasyon 2 kare; yalnızca kare değişince yeniden çizilir, salınım düğüm konumuyla yapılır.
## (Görsel kendi position.y'sini kullandığı için bir taşıyıcı düğümün çocuğu olmalıdır.)

enum Species { RUNNER, CRAWLER, BLOATER, SPITTER, ARMORED, FATTY, BRUTE }

const SKIN := Color("9db38a")
const SKIN_DARK := Color("7d9470")
const BLOOD := Color("7a1f22")
const EYE_GLOW := Color("ffe45c")
const MOUTH := Color("3a1418")

@export var species: Species = Species.RUNNER:
	set(v): species = v; queue_redraw()
@export var radius: float = 20.0:
	set(v): radius = v; queue_redraw()
@export var main_color: Color = Color("5a6b8a"):   ## kıyafet rengi
	set(v): main_color = v; queue_redraw()
@export var outline_width: float = 3.0:
	set(v): outline_width = v; queue_redraw()

var _frame: int = 0
var _anim_t: float = 0.0
var _bob_t: float = 0.0
var _w: float = 3.0   # ölçeğe göre çizgi kalınlığı
var _ol: Color = Color("1c1418")


func _ready() -> void:
	_anim_t = randf()
	_bob_t = randf() * TAU


func _process(delta: float) -> void:
	_anim_t += delta
	var interval := 0.14 if species == Species.RUNNER else (0.26 if species == Species.CRAWLER else 0.2)
	if _anim_t >= interval:
		_anim_t -= interval
		_frame = 1 - _frame
		queue_redraw()
	_bob_t += delta * 7.0
	match species:
		Species.CRAWLER:
			position.y = 0.0
		Species.FATTY, Species.BLOATER:
			position.y = sin(_bob_t * 0.6) * 1.2
		_:
			position.y = -absf(sin(_bob_t)) * 1.6


func _draw() -> void:
	var k := radius / 20.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	DrawUtil.shadow(self, Vector2(0, 19), 17.0 if species != Species.CRAWLER else 20.0, 5.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k * facing, k))
	_w = outline_width / k
	match species:
		Species.RUNNER: _draw_runner()
		Species.CRAWLER: _draw_crawler()
		Species.BLOATER: _draw_bloater()
		Species.SPITTER: _draw_spitter()
		Species.ARMORED: _draw_armored()
		Species.FATTY: _draw_fatty()
		Species.BRUTE: _draw_brute()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------- Türler ----------------

func _draw_runner() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f, main_color.darkened(0.45), 1.0)
	_arm(Vector2(-3, -4), Vector2(20, -6 + f * 2.0), 6.0)            # arka kol
	_torso(Rect2(-9, -8, 17, 19), main_color, true)
	_blood_spots([Vector2(-3, 0), Vector2(3, 6)])
	_head(Vector2(4, -17), 10.0, 0.0)
	_arm(Vector2(2, -4), Vector2(23, -3 - f * 2.0), 6.0)              # ön kol


func _draw_crawler() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	# Yerde sürünen gövde
	_ell(Vector2(-5, 10), 13.0, 7.0, main_color)
	_shape(PackedVector2Array([Vector2(-17, 7), Vector2(-22, 10), Vector2(-18, 13), Vector2(-20, 15), Vector2(-14, 14)]), BLOOD)
	_arm(Vector2(2, 9), Vector2(17 + f * 3.0, 14), 5.0)
	_head(Vector2(9, 4), 8.0, 0.25)
	_arm(Vector2(5, 10), Vector2(19 - f * 3.0, 16), 5.0)


func _draw_bloater() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.6, main_color.darkened(0.4), 0.8)
	_arm(Vector2(-6, -6), Vector2(14, -4 + f), 6.0)
	_ell(Vector2(0, 2), 16.0, 15.0, SKIN.lerp(Color("b0b86a"), 0.4))   # şişmiş gövde
	_shape(PackedVector2Array([Vector2(-15, -4), Vector2(15, -4), Vector2(13, 6), Vector2(-13, 6)]), main_color)   # yırtık atlet
	for p in [Vector2(-7, 9), Vector2(5, 11), Vector2(9, -1), Vector2(-10, 0)]:
		_circ(p, 2.6, Color("d6e05a"))   # irin kabarcıkları
	_head(Vector2(3, -18), 8.0, 0.0)
	_arm(Vector2(4, -6), Vector2(17, -2 - f), 6.0)


func _draw_spitter() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f, main_color.darkened(0.45), 1.0)
	_arm(Vector2(-4, -2), Vector2(14, 2 + f * 2.0), 5.0)
	draw_set_transform(Vector2.ZERO, 0.25 * facing, Vector2(radius / 20.0 * facing, radius / 20.0))   # kambur
	_torso(Rect2(-9, -7, 16, 17), main_color, true)
	_circ(Vector2(8, -9), 7.0, Color("b8e05a"))     # şişmiş asit kesesi
	_circ(Vector2(10, -11), 2.0, Color("e8ff9a"))
	_head(Vector2(4, -18), 9.0, 0.0, true)
	# salya / asit damlası
	draw_line(Vector2(13, -11), Vector2(14, -4 + f), _c(Color("8fe03a")), 2.4)
	draw_circle(Vector2(14, -3 + f), 2.2, _c(Color("8fe03a")))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(radius / 20.0 * facing, radius / 20.0))
	_arm(Vector2(0, -2), Vector2(16, 4 - f * 2.0), 5.0)


func _draw_armored() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var vest := main_color
	_legs(f * 0.7, Color("2e3440"), 1.15)
	_arm(Vector2(-6, -5), Vector2(17, -5 + f * 2.0), 7.0)
	_torso(Rect2(-12, -9, 23, 21), vest, false)
	# zırh plakaları
	for y in [-4.0, 2.0]:
		_shape(PackedVector2Array([Vector2(-9, y), Vector2(8, y), Vector2(7, y + 4.5), Vector2(-8, y + 4.5)]), vest.lightened(0.18))
	_ell(Vector2(-10, -7), 5.0, 4.0, vest.lightened(0.1))   # omuzluk
	_head(Vector2(3, -18), 10.0, 0.0)
	# kask + vizör
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(Vector2(3, -19) + Vector2(cos(a) * 11.5, sin(a) * 11.0))
	dome.append(Vector2(14.5, -16))
	dome.append(Vector2(-8.5, -16))
	_shape(dome, Color("4a5568"))
	draw_colored_polygon(PackedVector2Array([Vector2(4, -20), Vector2(15, -20), Vector2(15, -13), Vector2(5, -13)]), Color(0.55, 0.75, 0.9, 0.45))
	draw_polyline(PackedVector2Array([Vector2(4, -20), Vector2(15, -20), Vector2(15, -13), Vector2(5, -13), Vector2(4, -20)]), _ol, _w * 0.7)
	_arm(Vector2(3, -5), Vector2(20, -3 - f * 2.0), 7.0)


func _draw_fatty() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.5, main_color.darkened(0.4), 0.85)
	_arm(Vector2(-10, -6), Vector2(4, 2 + f), 7.0)
	_ell(Vector2(0, 2), 17.0, 16.0, Color("a9ad6e"))   # dev göbek
	# parlayan damarlar (patlamak üzere)
	var glow := Color("ff8a3d")
	for vein in [[Vector2(-8, -4), Vector2(-2, 2), Vector2(-6, 9)], [Vector2(6, -6), Vector2(3, 3), Vector2(9, 8)], [Vector2(0, 10), Vector2(4, 14)]]:
		draw_polyline(PackedVector2Array(vein), _c(glow), 2.0, true)
	_circ(Vector2(2, 3), 3.2, Color("ffcf5a"))
	_shape(PackedVector2Array([Vector2(-14, -9), Vector2(14, -9), Vector2(12, -3), Vector2(-12, -3)]), main_color)
	_head(Vector2(2, -19), 7.5, 0.0)
	_arm(Vector2(8, -6), Vector2(17, 1 - f), 7.0)


func _draw_brute() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.8, main_color.darkened(0.35), 1.25)
	_arm(Vector2(-8, -8), Vector2(14, -8 + f * 2.0), 8.0)
	_torso(Rect2(-13, -11, 25, 23), SKIN_DARK, false)   # çıplak kaslı gövde
	_shape(PackedVector2Array([Vector2(-13, 7), Vector2(12, 7), Vector2(13, 14), Vector2(-14, 14)]), main_color)   # yırtık pantolon üstü
	# dikiş izleri
	draw_line(Vector2(-6, -6), Vector2(4, 2), _c(MOUTH), 1.6)
	for i in 4:
		var p := Vector2(-6, -6).lerp(Vector2(4, 2), (i + 0.5) / 4.0)
		draw_line(p + Vector2(-2, 2), p + Vector2(2, -2), _c(MOUTH), 1.2)
	_blood_spots([Vector2(6, -2), Vector2(-8, 3)])
	_head(Vector2(3, -20), 9.0, 0.0, false, Color("ff4040"))
	# dev kol + yumruk
	_arm(Vector2(4, -7), Vector2(22, 2 - f * 2.0), 10.0)
	_circ(Vector2(23, 3 - f * 2.0), 7.0, SKIN_DARK)


# ---------------- Parçalar ----------------

func _legs(f: float, col: Color, scale_w: float) -> void:
	var w := 5.0 * scale_w
	_ell(Vector2(-5 - f * 2.0, 13), w, 7.0, col)
	_ell(Vector2(5 + f * 2.0, 13), w, 7.0, col)
	_ell(Vector2(-4 - f * 2.0, 18.5), w + 1.0, 2.8, Color("2a2420"))
	_ell(Vector2(6 + f * 2.0, 18.5), w + 1.0, 2.8, Color("2a2420"))


func _torso(r: Rect2, col: Color, torn: bool) -> void:
	var pts := PackedVector2Array([r.position + Vector2(3, 0), Vector2(r.end.x - 3, r.position.y),
		Vector2(r.end.x, r.position.y + 4), Vector2(r.end.x, r.end.y)])
	if torn:   # yırtık etek: zikzak alt kenar
		var n := 5
		for i in range(1, n + 1):
			var x := lerpf(r.end.x, r.position.x, float(i) / n)
			pts.append(Vector2(x, r.end.y - (4.0 if i % 2 == 1 else 0.0)))
	else:
		pts.append(Vector2(r.position.x, r.end.y))
	pts.append(Vector2(r.position.x, r.position.y + 4))
	_shape(pts, col)


func _arm(shoulder: Vector2, hand: Vector2, thick: float) -> void:
	draw_line(shoulder, hand, _ol, thick + _w * 2.0, true)
	draw_line(shoulder, hand, _c(SKIN), thick, true)
	draw_circle(hand, thick * 0.5 + _w * 0.6, _ol)
	draw_circle(hand, thick * 0.5, _c(SKIN))


func _head(c: Vector2, r: float, tilt: float, open_mouth: bool = false, eye_col: Color = EYE_GLOW) -> void:
	_circ(c, r, SKIN)
	_shape(PackedVector2Array([c + Vector2(-r * 0.9, -r * 0.35), c + Vector2(-r * 0.4, -r * 1.05),
		c + Vector2(r * 0.2, -r * 0.8), c + Vector2(-r * 0.2, -r * 0.45)]), Color("3d3a33"), false)   # seyrek saç
	var e1 := c + Vector2(r * 0.25, -r * 0.15 + tilt * 4.0)
	var e2 := c + Vector2(r * 0.75, -r * 0.05 + tilt * 4.0)
	draw_circle(e1, r * 0.3, _c(MOUTH))
	draw_circle(e2, r * 0.24, _c(MOUTH))
	draw_circle(e1 + Vector2(0.6, 0), r * 0.12, eye_col)
	draw_circle(e2 + Vector2(0.4, 0.3), r * 0.09, eye_col)
	var my := c.y + r * 0.45
	if open_mouth:
		draw_circle(Vector2(c.x + r * 0.6, my), r * 0.3, _c(MOUTH))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(c.x + r * 0.15, my - 1), Vector2(c.x + r * 0.95, my - 2),
			Vector2(c.x + r * 0.85, my + 2), Vector2(c.x + r * 0.25, my + 2.5)]), _c(MOUTH))
		draw_rect(Rect2(c.x + r * 0.4, my - 1.5, 1.6, 1.8), Color("e8e0c8"))
		draw_rect(Rect2(c.x + r * 0.65, my - 1.8, 1.6, 1.8), Color("e8e0c8"))


func _blood_spots(points: Array) -> void:
	for p: Vector2 in points:
		draw_circle(p, 2.4, _c(BLOOD))
		draw_circle(p + Vector2(1.6, 2.2), 1.3, _c(BLOOD))


func _shape(pts: PackedVector2Array, col: Color, outlined: bool = true) -> void:
	draw_colored_polygon(pts, _c(col))
	if outlined:
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, _ol, _w, true)


func _ell(center: Vector2, rx: float, ry: float, col: Color) -> void:
	_shape(DrawUtil.ellipse_points(center, rx, ry, 18), col)


func _circ(center: Vector2, r: float, col: Color) -> void:
	draw_circle(center, r + _w * 0.5, _ol)
	draw_circle(center, maxf(r - _w * 0.5, 0.5), _c(col))
