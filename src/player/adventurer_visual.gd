@tool
class_name AdventurerVisual
extends EntityVisual
## Oyuncu karakteri (yer tutucu çizim): sarı saçlı kaşif.
## Fötr şapka, deri ceket, haki gömlek, kemer, çapraz askılı çanta, botlar.
## Tasarım birimleri: ayaklar y=+31, şapka tepesi y=-47. size_scale ile büyütülür.
## İleride sprite'a geçince bu düğümü EntityVisual arayüzünü koruyan bir Sprite2D ile değiştirin.

@export var size_scale: float = 1.25:
	set(v): size_scale = v; queue_redraw()
@export var outline_width: float = 3.0:
	set(v): outline_width = v; queue_redraw()

@export_group("Renkler")
@export var skin_color: Color = Color("ffd9b0")
@export var hair_color: Color = Color("ffd84a")
@export var hair_shade: Color = Color("e8b52e")
@export var hat_color: Color = Color("9a6532")
@export var hat_band_color: Color = Color("3b2416")
@export var jacket_color: Color = Color("7a4a26")
@export var shirt_color: Color = Color("e3cf98")
@export var pants_color: Color = Color("a08c5e")
@export var boot_color: Color = Color("4a2e1a")
@export var strap_color: Color = Color("5c3b1e")
@export var buckle_color: Color = Color("f0c95a")
@export var outline_color: Color = Color("2b1d2e")

var _walk_phase: float = 0.0
var _motion: float = 0.0


func set_motion(velocity_ratio: Vector2) -> void:
	_motion = clampf(velocity_ratio.length(), 0.0, 1.0)


func _process(delta: float) -> void:
	if _motion > 0.05:
		_walk_phase += delta * (9.0 + 7.0 * _motion)
		queue_redraw()
	elif _walk_phase != 0.0:
		_walk_phase = 0.0
		queue_redraw()


func _draw() -> void:
	var s := size_scale
	var swing := sin(_walk_phase) * _motion
	var bob := -absf(sin(_walk_phase)) * 3.0 * _motion   # yürürken hafif zıplama

	# Gölge (zıplamadan etkilenmez)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	_ellipse(Vector2(0, 31), 19.0, 5.5, Color(0, 0, 0, 0.25), false)

	# Geri kalan her şey bakış yönüne göre aynalanır
	draw_set_transform(Vector2(0, bob * s), 0.0, Vector2(s * facing, s))

	# --- Saçın arka kısmı (başın arkasında) ---
	_ellipse(Vector2(-5, -17), 15.0, 15.0, hair_shade)

	# --- Botlar ---
	_ellipse(Vector2(-7, 27 - maxf(swing, 0.0) * 4.0), 7.0, 4.8, boot_color)
	_ellipse(Vector2(7, 27 - maxf(-swing, 0.0) * 4.0), 7.0, 4.8, boot_color)

	# --- Pantolon ---
	_shape(_rounded_rect(Rect2(-11, 14, 22, 11), 3.0), pants_color)

	# --- Arka kol ---
	_ellipse(Vector2(-15, 8 + swing * 2.5), 5.0, 7.0, jacket_color)
	_circle(Vector2(-15, 14 + swing * 2.5), 3.6, skin_color)

	# --- Gövde: deri ceket + haki gömlek ---
	_shape(_rounded_rect(Rect2(-14, -3, 28, 21), 8.0), jacket_color)
	_shape(PackedVector2Array([Vector2(-5, -3), Vector2(6, -3), Vector2(4, 16), Vector2(-3, 16)]), shirt_color)
	# Yaka
	_shape(PackedVector2Array([Vector2(-6, -3), Vector2(0, -3), Vector2(-3, 4)]), jacket_color.darkened(0.15))
	_shape(PackedVector2Array([Vector2(1, -3), Vector2(7, -3), Vector2(4, 4)]), jacket_color.darkened(0.15))

	# --- Kemer ---
	_shape(_rounded_rect(Rect2(-13.5, 12, 27, 4.5), 1.5), hat_band_color)
	_shape(_rounded_rect(Rect2(1, 11.5, 6, 5.5), 1.0), buckle_color)

	# --- Çapraz çanta askısı + çanta ---
	draw_line(Vector2(-10, -2), Vector2(12, 14), outline_color, 6.0, true)
	draw_line(Vector2(-10, -2), Vector2(12, 14), _c(strap_color), 3.0, true)
	_shape(_rounded_rect(Rect2(8, 12, 11, 10), 2.5), strap_color)
	_shape(_rounded_rect(Rect2(8, 12, 11, 4), 1.5), strap_color.darkened(0.2))

	# --- Ön kol ---
	_ellipse(Vector2(15, 8 - swing * 2.5), 5.0, 7.0, jacket_color)
	_circle(Vector2(15, 14 - swing * 2.5), 3.6, skin_color)

	# --- Kafa ---
	_circle(Vector2(1, -17), 16.0, skin_color)
	# --- Saç: başın arkasından dökülen sarı saç + şapkanın altından taşan kâkül ---
	_shape(PackedVector2Array([Vector2(-15, -26), Vector2(-6, -28), Vector2(-8, -18), Vector2(-11, -8),
			Vector2(-15, -6), Vector2(-19, -12), Vector2(-18, -20)]), hair_color)
	_shape(PackedVector2Array([Vector2(-11, -25), Vector2(13, -25), Vector2(14, -19), Vector2(9, -21),
			Vector2(6, -17), Vector2(2, -21), Vector2(-2, -18), Vector2(-5, -22), Vector2(-10, -19)]), hair_color)

	# --- Yüz ---
	for ex in [5.0, 12.0]:
		draw_circle(Vector2(ex, -14.5), 2.8, outline_color)
		draw_circle(Vector2(ex + 0.9, -15.6), 1.0, Color.WHITE)
	draw_circle(Vector2(14, -9.5), 3.0, Color(1.0, 0.5, 0.5, 0.45))   # yanak
	draw_arc(Vector2(8.5, -10.5), 3.4, 0.35, PI - 0.35, 10, outline_color, 1.8, true)   # gülümseme

	# --- Fötr şapka ---
	_ellipse(Vector2(1, -30), 24.0, 6.0, hat_color)   # siper
	_shape(PackedVector2Array([Vector2(-12, -30), Vector2(-10, -43), Vector2(-3, -47), Vector2(1, -44),
			Vector2(5, -47), Vector2(11, -43), Vector2(13, -30)]), hat_color)   # tepe (ortası çukur)
	_shape(PackedVector2Array([Vector2(-11.6, -36), Vector2(12.2, -36), Vector2(12.8, -31), Vector2(-11.8, -31)]),
			hat_band_color)   # şapka bandı

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------- Çizim yardımcıları ----------------

func _shape(pts: PackedVector2Array, col: Color, outlined: bool = true) -> void:
	draw_colored_polygon(pts, _c(col))
	if outlined:
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, outline_color, outline_width, true)


func _ellipse(center: Vector2, rx: float, ry: float, col: Color, outlined: bool = true) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	if outlined:
		_shape(pts, col)
	else:
		draw_colored_polygon(pts, col)


func _circle(center: Vector2, r: float, col: Color) -> void:
	draw_circle(center, r + outline_width * 0.5, outline_color)
	draw_circle(center, maxf(r - outline_width * 0.5, 0.5), _c(col))


func _rounded_rect(r: Rect2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var corners := [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI / 2.0],
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0],
		[Vector2(r.position.x + rad, r.end.y - rad), PI / 2.0],
		[Vector2(r.position.x + rad, r.position.y + rad), PI],
	]
	for c in corners:
		for i in 4:
			var a: float = c[1] + (PI / 2.0) * i / 3.0
			pts.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	return pts
