@tool
class_name AdventurerVisual
extends EntityVisual
## Hayatta kalan (yer tutucu çizim). Renkler ve aksesuar CharacterData'dan gelir (apply_character).
## Tasarım birimleri: ayaklar y=+31, saç tepesi y=-44. size_scale ile büyütülür.
## İleride sprite'a geçince bu düğümü EntityVisual arayüzünü koruyan bir Sprite2D ile değiştirin.

@export var size_scale: float = 1.25:
	set(v): size_scale = v; queue_redraw()
@export var outline_width: float = 3.0:
	set(v): outline_width = v; queue_redraw()

@export_group("Renkler")
@export var skin_color: Color = Color("ffd9b0")
@export var hair_color: Color = Color("ffd84a")
@export var hair_shade: Color = Color("e8b52e")
@export var jacket_color: Color = Color("7a4a26")
@export var shirt_color: Color = Color("e3cf98")
@export var pants_color: Color = Color("a08c5e")
@export var boot_color: Color = Color("4a2e1a")
@export var belt_color: Color = Color("3b2416")
@export var buckle_color: Color = Color("f0c95a")
@export var outline_color: Color = Color("2b1d2e")
@export var accessory: CharacterData.Accessory = CharacterData.Accessory.NONE:
	set(v): accessory = v; queue_redraw()
@export var accessory_color: Color = Color("e04848")

var _walk_phase: float = 0.0
var _motion: float = 0.0
var _idle_t: float = 0.0


## Karakter verisinden renkleri ve aksesuarı alır
func apply_character(c: CharacterData) -> void:
	if c == null:
		return
	skin_color = c.skin_color
	hair_color = c.hair_color
	hair_shade = c.hair_color.darkened(0.15)
	jacket_color = c.jacket_color
	shirt_color = c.shirt_color
	pants_color = c.pants_color
	accessory_color = c.accessory_color
	accessory = c.accessory
	queue_redraw()


func set_motion(velocity_ratio: Vector2) -> void:
	_motion = clampf(velocity_ratio.length(), 0.0, 1.0)


func _process(delta: float) -> void:
	if _motion > 0.05:
		_walk_phase += delta * (9.0 + 7.0 * _motion)
	elif _walk_phase != 0.0:
		_walk_phase = 0.0
	_idle_t += delta   # nefes alma (dururken hafif esneme)
	queue_redraw()


func _draw() -> void:
	var s := size_scale
	var swing := sin(_walk_phase) * _motion
	var bob := -absf(sin(_walk_phase)) * 3.5 * _motion   # yürürken hafif zıplama
	# Squash & stretch: adım yere basınca basık, havadayken uzun; dururken nefes
	var stretch := cos(_walk_phase * 2.0) * 0.07 * _motion
	if _motion <= 0.05:
		stretch = sin(_idle_t * 2.6) * 0.022
	var sy := 1.0 + stretch
	var sx := 1.0 - stretch * 0.8

	# Yumuşak gölge (zıpladıkça küçülür ve açılır)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var lift := -bob / 3.5
	DrawUtil.soft_shadow(self, Vector2(0, 31), 18.0 - lift * 3.0, 5.5 - lift, 1.15 - lift * 0.35)

	# Geri kalan her şey bakış yönüne göre aynalanır; esneme ayak hizasından (y=31)
	var foot := 31.0 * s
	draw_set_transform(Vector2(0, foot - foot * sy + bob * s), 0.0, Vector2(s * sx * facing, s * sy))

	# --- Saçın arka kısmı (başın arkasında) ---
	_ellipse(Vector2(-5, -17), 15.0, 15.0, hair_shade)

	# --- Botlar ---
	for side in [-1.0, 1.0]:
		var lift_b := maxf(swing * side * -1.0, 0.0) * 4.0
		var bc := Vector2(7.0 * side, 27 - lift_b)
		_ellipse(bc, 7.0, 4.8, boot_color)
		draw_line(bc + Vector2(-5, 3.2), bc + Vector2(5, 3.2), _c(boot_color.lightened(0.35)), 1.6)   # taban
		draw_line(bc + Vector2(-1.5, -3), bc + Vector2(2, -1), _c(boot_color.lightened(0.5)), 1.0)     # bağcık

	# --- Pantolon ---
	_shape(_rounded_rect(Rect2(-11, 14, 22, 11), 3.0), pants_color)
	draw_line(Vector2(0, 17), Vector2(0, 24), _c(pants_color.darkened(0.35)), 1.4)        # ön dikiş
	draw_line(Vector2(-8, 21), Vector2(-3, 22), _c(pants_color.darkened(0.25)), 1.2)      # diz kırışığı
	draw_line(Vector2(4, 22), Vector2(8, 21), _c(pants_color.darkened(0.25)), 1.2)

	# --- Arka kol ---
	_ellipse(Vector2(-15, 8 + swing * 2.5), 5.0, 7.0, jacket_color.darkened(0.12))   # arka kol gölgede
	draw_line(Vector2(-19, 12 + swing * 2.5), Vector2(-11, 12 + swing * 2.5), _c(jacket_color.darkened(0.4)), 1.6)
	_circle(Vector2(-15, 14 + swing * 2.5), 3.6, skin_color.darkened(0.08))

	# --- Gövde: deri ceket + haki gömlek ---
	_shape(_rounded_rect(Rect2(-14, -3, 28, 21), 8.0), jacket_color)
	_shape(PackedVector2Array([Vector2(-5, -3), Vector2(6, -3), Vector2(4, 16), Vector2(-3, 16)]), shirt_color)
	# Gömlek düğmeleri + ceket fermuar kenarı
	for by in [2.0, 7.0]:
		draw_circle(Vector2(0.6, by), 0.9, _c(shirt_color.darkened(0.45)))
	draw_line(Vector2(-5, -1), Vector2(-3.4, 15), _c(jacket_color.darkened(0.35)), 1.3)
	draw_line(Vector2(6, -1), Vector2(4.2, 15), _c(jacket_color.darkened(0.35)), 1.3)
	# Göğüs cepleri (kapaklı)
	for px in [-11.5, 7.0]:
		draw_rect(Rect2(px, 3, 4.5, 4.5), _c(jacket_color.darkened(0.12)))
		draw_line(Vector2(px - 0.3, 3), Vector2(px + 4.8, 3), _c(jacket_color.darkened(0.4)), 1.4)
		draw_circle(Vector2(px + 2.25, 4.2), 0.7, _c(buckle_color))
	# Omuz dikişleri ve ceketin alt gölgesi
	draw_arc(Vector2(-10, 1), 4.0, PI * 1.1, PI * 1.6, 5, _c(jacket_color.darkened(0.3)), 1.2)
	draw_arc(Vector2(10, 1), 4.0, PI * 1.4, PI * 1.9, 5, _c(jacket_color.darkened(0.3)), 1.2)
	# Yaka
	_shape(PackedVector2Array([Vector2(-6, -3), Vector2(0, -3), Vector2(-3, 4)]), jacket_color.darkened(0.15))
	_shape(PackedVector2Array([Vector2(1, -3), Vector2(7, -3), Vector2(4, 4)]), jacket_color.darkened(0.15))

	# --- Kemer ---
	_shape(_rounded_rect(Rect2(-13.5, 12, 27, 4.5), 1.5), belt_color)
	for lx in [-9.0, -3.0, 9.5]:   # kemer köprüleri
		draw_line(Vector2(lx, 12.2), Vector2(lx, 16.3), _c(belt_color.lightened(0.25)), 1.2)
	_shape(_rounded_rect(Rect2(1, 11.5, 6, 5.5), 1.0), buckle_color)
	draw_rect(Rect2(2.6, 13.1, 2.8, 2.3), _c(buckle_color.darkened(0.45)))

	# --- Ön kol ---
	_ellipse(Vector2(15, 8 - swing * 2.5), 5.0, 7.0, jacket_color)
	draw_line(Vector2(11, 12 - swing * 2.5), Vector2(19, 12 - swing * 2.5), _c(jacket_color.darkened(0.35)), 1.6)   # kol manşeti
	_circle(Vector2(15, 14 - swing * 2.5), 3.6, skin_color)

	# --- Kafa ---
	draw_colored_polygon(DrawUtil.ellipse_points(Vector2(1, -2), 9.0, 3.0, 12), Color(0, 0, 0, 0.22))   # boyun gölgesi
	_circle(Vector2(1, -17), 16.0, skin_color)
	# Saçın alnına düşen gölgesi
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -21), Vector2(-4, -19), Vector2(4, -20), Vector2(12, -19),
			Vector2(15, -17), Vector2(10, -16.5), Vector2(2, -17), Vector2(-6, -16), Vector2(-12, -17)]),
			Color(skin_color.darkened(0.25), 0.6 * (1.0 - flash)))
	# --- Saç: arkadan dökülen tutam + başın üstünü örten dağınık sarı saç ve kâkül ---
	_shape(PackedVector2Array([Vector2(-15, -26), Vector2(-6, -28), Vector2(-8, -18), Vector2(-11, -8),
			Vector2(-15, -6), Vector2(-19, -12), Vector2(-18, -20)]), hair_color)
	_shape(PackedVector2Array([Vector2(-15, -19), Vector2(-17, -28), Vector2(-11, -35), Vector2(-3, -39),
			Vector2(1, -44), Vector2(4, -38), Vector2(9, -37), Vector2(15, -32), Vector2(18, -24),
			Vector2(16, -19), Vector2(12, -22), Vector2(9, -18), Vector2(6, -23), Vector2(2, -19),
			Vector2(-1, -24), Vector2(-5, -21), Vector2(-8, -25), Vector2(-12, -19)]), hair_color)
	_shape(PackedVector2Array([Vector2(-8, -33), Vector2(0, -36), Vector2(6, -34), Vector2(0, -33)]),
			hair_shade, false)   # saç parıltısı / tutam çizgisi

	# --- Yüz ---
	for ex in [5.0, 12.0]:
		draw_circle(Vector2(ex, -14.5), 2.8, outline_color)
		draw_circle(Vector2(ex + 0.9, -15.6), 1.0, Color.WHITE)
	draw_circle(Vector2(14, -9.5), 3.0, Color(1.0, 0.5, 0.5, 0.45))   # yanak
	# Gülümseme: küçük açık ağız + pembe dil
	var mouth := PackedVector2Array([Vector2(11.5, -9.5)]) + _arc_points(Vector2(9.0, -9.5), 2.5, 2.6) + PackedVector2Array([Vector2(6.5, -9.5)])
	draw_colored_polygon(mouth, _c(Color("7a2f3a")))
	draw_circle(Vector2(9.0, -7.9), 1.1, _c(Color("ff8a9a")))

	_draw_accessory()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_accessory() -> void:
	var col := accessory_color
	match accessory:
		CharacterData.Accessory.HEADBAND:
			_shape(PackedVector2Array([Vector2(-15, -27), Vector2(16, -25), Vector2(16, -20), Vector2(-15, -22)]), col)
			_shape(PackedVector2Array([Vector2(-14, -25), Vector2(-24, -27), Vector2(-22, -20), Vector2(-14, -22)]), col)
		CharacterData.Accessory.BEARD:
			_shape(PackedVector2Array([Vector2(-2, -12), Vector2(3, -6), Vector2(9, -4), Vector2(15, -7),
					Vector2(17, -13), Vector2(15, -2), Vector2(9, 3), Vector2(2, 1), Vector2(-3, -5)]), col)
			draw_colored_polygon(PackedVector2Array([Vector2(6.5, -9.5), Vector2(11.5, -9.5), Vector2(9, -7.5)]), _c(Color("7a2f3a")))
		CharacterData.Accessory.GLASSES:
			for ex in [5.0, 12.5]:
				draw_arc(Vector2(ex, -14.5), 4.6, 0.0, TAU, 18, outline_color, 1.8, true)
			draw_line(Vector2(9.6, -14.8), Vector2(7.9, -14.8), outline_color, 1.6)
			draw_line(Vector2(0.4, -15), Vector2(-8, -17), outline_color, 1.6)
		CharacterData.Accessory.GOGGLES:
			_shape(PackedVector2Array([Vector2(-15, -28), Vector2(16, -27), Vector2(16, -23), Vector2(-15, -24)]), Color("3b2416"))
			for ex in [4.0, 12.0]:
				_circle(Vector2(ex, -27), 4.6, col)
				draw_circle(Vector2(ex - 1.2, -28.2), 1.4, Color(1, 1, 1, 0.8))
		CharacterData.Accessory.HELMET:   # asker kaskı
			var dome := PackedVector2Array()
			for i in 15:
				var a := PI + PI * i / 14.0
				dome.append(Vector2(1, -22) + Vector2(cos(a) * 18.0, sin(a) * 17.0))
			dome.append(Vector2(21, -20))
			dome.append(Vector2(-19, -20))
			_shape(dome, col)
			_shape(PackedVector2Array([Vector2(-19, -22), Vector2(21, -22), Vector2(22, -18), Vector2(-20, -18)]), col.darkened(0.2))
			draw_line(Vector2(-14, -18), Vector2(-10, -4), outline_color, 1.6)   # çene kayışı
		CharacterData.Accessory.APRON:   # kasap önlüğü (kanlı)
			_shape(PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(11, 22), Vector2(-11, 22)]), col)
			draw_circle(Vector2(3, 9), 2.6, _c(Color("8c2a2a")))
			draw_circle(Vector2(-4, 15), 1.8, _c(Color("8c2a2a")))
			draw_circle(Vector2(6, 17), 1.4, _c(Color("8c2a2a")))
		CharacterData.Accessory.CAP:   # ters kasket
			_shape(PackedVector2Array([Vector2(-16, -24), Vector2(-12, -34), Vector2(0, -38), Vector2(12, -35),
					Vector2(17, -26), Vector2(14, -23), Vector2(-14, -22)]), col)
			_shape(PackedVector2Array([Vector2(-15, -26), Vector2(-27, -24), Vector2(-26, -20), Vector2(-14, -22)]), col.darkened(0.2))
		CharacterData.Accessory.POLICE_CAP:   # siperlikli polis şapkası + rozet
			_shape(PackedVector2Array([Vector2(-17, -24), Vector2(-15, -36), Vector2(16, -37), Vector2(19, -25)]), col)
			_shape(PackedVector2Array([Vector2(-17, -26), Vector2(19, -26), Vector2(20, -22), Vector2(-17, -22)]), Color("15151a"))
			_shape(PackedVector2Array([Vector2(10, -24), Vector2(26, -22), Vector2(25, -19), Vector2(10, -21)]), Color("15151a"))
			_circle(Vector2(2, -31), 3.0, Color("f0c95a"))
		CharacterData.Accessory.GAS_MASK:   # gaz maskesi
			_shape(PackedVector2Array([Vector2(-1, -20), Vector2(17, -20), Vector2(18, -6), Vector2(8, -1), Vector2(0, -6)]), col)
			for ex in [5.0, 12.5]:
				_circle(Vector2(ex, -15), 3.6, Color("9ad8c8"))
			_circle(Vector2(12, -4), 5.0, Color("3a3d42"))
			draw_line(Vector2(-1, -16), Vector2(-14, -18), outline_color, 2.0)
		CharacterData.Accessory.HOOD:   # tarikat kukuletası
			var hood := PackedVector2Array([Vector2(-20, -6), Vector2(-21, -26), Vector2(-12, -40), Vector2(4, -44),
				Vector2(16, -36), Vector2(20, -22), Vector2(14, -22), Vector2(10, -32), Vector2(-4, -32), Vector2(-10, -20), Vector2(-10, -4)])
			_shape(hood, col)
			draw_line(Vector2(-6, -38), Vector2(6, -40), _c(col.lightened(0.2)), 2.0)
		CharacterData.Accessory.STRAW_HAT:   # geniş kenarlı hasır şapka
			_shape(PackedVector2Array([Vector2(-28, -25), Vector2(30, -25), Vector2(26, -20), Vector2(-24, -20)]), col)
			_shape(PackedVector2Array([Vector2(-13, -25), Vector2(-10, -37), Vector2(12, -38), Vector2(15, -25)]), col)
			_shape(PackedVector2Array([Vector2(-13, -28), Vector2(15, -28), Vector2(15, -25), Vector2(-13, -25)]), Color("b8402e"), false)
		CharacterData.Accessory.SKATE_HELMET:   # kaykay kaskı + çıkartma
			var dome := PackedVector2Array()
			for i in 13:
				var ang := PI + PI * i / 12.0
				dome.append(Vector2(1, -24) + Vector2(cos(ang) * 17.0, sin(ang) * 15.0))
			_shape(dome, col)
			_circle(Vector2(-6, -32), 3.0, Color("ffd84a"))
			_shape(PackedVector2Array([Vector2(4, -36), Vector2(10, -34), Vector2(7, -30)]), Color("ffffff"))


# ---------------- Çizim yardımcıları ----------------

func _shape(pts: PackedVector2Array, col: Color, outlined: bool = true) -> void:
	var c := _c(col)
	DrawUtil.fill(self, pts, c)   # üstten ışık: dikey gradyan
	if outlined and c.a > 0.5:
		DrawUtil._rim_light(self, pts, c)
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
	var inner := maxf(r - outline_width * 0.5, 0.5)
	if inner < 3.0:
		draw_circle(center, inner, _c(col))
		return
	DrawUtil.fill(self, DrawUtil.ellipse_points(center, inner, inner, 20), _c(col))
	if inner >= 6.0:
		DrawUtil._specular(self, center, inner, inner)


## Alt yarım elips noktaları (soldan sağa değil, sağdan sola)
func _arc_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(1, 8):
		var a := PI * i / 8.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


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
