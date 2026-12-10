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
@export var outline_color: Color = Color("1c1418")   ## zombilerle aynı kontur
@export var accessory: CharacterData.Accessory = CharacterData.Accessory.NONE:
	set(v): accessory = v; queue_redraw()
@export var accessory_color: Color = Color("e04848")
@export var aura_color: Color = Color(0, 0, 0, 0)   ## kıyafet parıltısı (Elit / ortak kıyafetler); a=0 kapalı

## Ayak altındaki oyuncu halkası (oyunda açık; menü ikonlarında kapalı)
@export var show_ring: bool = true

const HEAD_C := Vector2(3, -19)
const HEAD_R := 12.0
const OLD_HEAD_C := Vector2(1, -17)   # aksesuarların tasarlandığı eski kafa
const OLD_HEAD_R := 16.0

var _walk_phase: float = 0.0
var _motion: float = 0.0
var _idle_t: float = 0.0


## Karakter verisinden renkleri ve aksesuarı alır; skin "?" = karakterin giydiği kıyafet (Cosmetics), "" = varsayılan
func apply_character(c: CharacterData, skin: String = "?") -> void:
	if c == null:
		return
	boot_color = Color("4a2e1a")
	aura_color = Color(0, 0, 0, 0)
	skin_color = c.skin_color
	hair_color = _readable(c.hair_color, 0.28)
	hair_shade = hair_color.darkened(0.15)
	jacket_color = _readable(c.jacket_color, 0.5)    # koyu asfaltta kaybolmasın
	shirt_color = c.shirt_color
	pants_color = _readable(c.pants_color, 0.34)
	accessory_color = _readable(c.accessory_color, 0.4)
	accessory = c.accessory
	if not Engine.is_editor_hint():
		apply_skin(Cosmetics.colors(Cosmetics.equipped(String(c.id)) if skin == "?" else skin, c))
	queue_redraw()


## Kıyafet renklerini uygular (Cosmetics.colors sözlüğü)
func apply_skin(d: Dictionary) -> void:
	if d.is_empty():
		return
	if d.has("jacket"):
		jacket_color = _readable(d["jacket"], 0.16)
	if d.has("shirt"):
		shirt_color = d["shirt"]
	if d.has("pants"):
		pants_color = _readable(d["pants"], 0.16)
	if d.has("boot"):
		boot_color = d["boot"]
	if d.has("hair"):
		hair_color = d["hair"]
		hair_shade = hair_color.darkened(0.15)
	if d.has("accessory_color"):
		accessory_color = d["accessory_color"]
	if d.has("aura"):
		aura_color = d["aura"]
	queue_redraw()


## Rengin parlaklığını (HSV v) en az min_v'ye çıkarır, tonu korur
static func _readable(col: Color, min_v: float) -> Color:
	if col.v >= min_v:
		return col
	return Color.from_hsv(col.h, col.s, min_v, col.a)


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

	# Yumuşak gölge (zıpladıkça küçülür ve açılır) + oyuncu halkası (kalabalıkta ve koyu asfaltta seçilsin)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var lift := -bob / 3.5
	DrawUtil.soft_shadow(self, Vector2(0, 31), 18.0 - lift * 3.0, 5.5 - lift, 1.15 - lift * 0.35)
	if aura_color.a > 0.0:   # kıyafet parıltısı: ayak altında nabız gibi atan ışık + yükselen kıvılcımlar
		var pulse := 0.5 + 0.5 * sin(_idle_t * 3.0)
		for k in 3:
			var rr := 22.0 + k * 5.0 + pulse * 2.0
			draw_colored_polygon(DrawUtil.ellipse_points(Vector2(0, 31), rr, rr * 0.36, 24),
				Color(aura_color, (0.16 - k * 0.045) * (0.7 + 0.3 * pulse)))
		for k in 5:
			var t := fposmod(_idle_t * 0.55 + k * 0.2, 1.0)
			var px := sin(k * 2.4 + _idle_t * 1.3) * 15.0
			draw_circle(Vector2(px, 28.0 - t * 62.0), 1.8 * (1.0 - t) + 0.4, Color(aura_color.lightened(0.3), 0.75 * (1.0 - t)))
	if show_ring:
		var ring := DrawUtil.ellipse_points(Vector2(0, 31), 19.0, 6.5, 28)
		ring.append(ring[0])
		draw_polyline(ring, Color(1.0, 0.86, 0.45, 0.20), 4.0, true)
		draw_polyline(ring, Color(1.0, 0.9, 0.6, 0.55), 1.6, true)

	# Geri kalan her şey bakış yönüne göre aynalanır; esneme ayak hizasından (y=31)
	var foot := 31.0 * s
	var origin := Vector2(0, foot - foot * sy + bob * s)
	var sc := Vector2(s * sx * facing, s * sy)
	draw_set_transform(origin, 0.0, sc)

	# --- Bacaklar + botlar (arka bacak gölgede) ---
	for side: float in [-1.0, 1.0]:
		var dx := 5.0 * side + swing * 2.6 * side
		var lift_b := maxf(swing * side, 0.0) * 3.0
		var pc := pants_color if side > 0.0 else pants_color.darkened(0.14)
		_ellipse(Vector2(dx, 20.5 - lift_b * 0.5), 5.6, 7.6, pc)
		if side > 0.0:   # dizde kir / yama
			draw_colored_polygon(DrawUtil.ellipse_points(Vector2(dx + 1.0, 21.0), 2.6, 1.8, 8), _c(pc.darkened(0.3)))
		var bc := Vector2(dx + 1.0, 28.2 - lift_b)
		_ellipse(bc, 6.6, 3.8, boot_color if side > 0.0 else boot_color.darkened(0.15))
		draw_line(bc + Vector2(-5, 2.6), bc + Vector2(5.5, 2.6), _c(boot_color.darkened(0.5)), 1.6)   # taban

	# --- Arka kol (gölgede) ---
	_limb(Vector2(-8, -2), Vector2(-12.5, 11.0 + swing * 2.6), 7.0, jacket_color.darkened(0.18), skin_color.darkened(0.12))

	# --- Gövde: omuzlu ceket, önü açık, içte gömlek ---
	var torso := PackedVector2Array([Vector2(-10, -8), Vector2(9, -8), Vector2(13, -3), Vector2(12, 16),
		Vector2(-12, 16), Vector2(-13, -3)])
	_shape(torso, jacket_color)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -2), Vector2(-8, -2), Vector2(-8.5, 15), Vector2(-11.5, 15)]), Color(0, 0, 0, 0.18))   # sırt gölgesi
	_shape(PackedVector2Array([Vector2(2, -8), Vector2(8, -8), Vector2(7.5, 13), Vector2(2.5, 13)]), shirt_color, false)
	draw_line(Vector2(2, -7), Vector2(2.5, 13), _c(jacket_color.darkened(0.45)), 1.4)   # ceket kenarları
	draw_line(Vector2(8, -7), Vector2(7.5, 13), _c(jacket_color.darkened(0.45)), 1.4)
	# yaka
	_shape(PackedVector2Array([Vector2(1, -8), Vector2(5, -8), Vector2(2.5, -2)]), jacket_color.darkened(0.12))
	_shape(PackedVector2Array([Vector2(5, -8), Vector2(9.5, -8), Vector2(7.5, -2)]), jacket_color.darkened(0.12))
	# cep + kir lekeleri + küçük kan sıçraması (kıyamette hayatta kalan)
	draw_rect(Rect2(-9.5, 3, 5, 4.5), _c(jacket_color.darkened(0.16)))
	draw_line(Vector2(-9.8, 3), Vector2(-4.2, 3), _c(jacket_color.darkened(0.45)), 1.3)
	for d in [[Vector2(-6, 10), 2.2], [Vector2(10, 4), 1.6], [Vector2(-10, -4), 1.4]]:
		draw_circle(d[0], d[1], Color(0.12, 0.08, 0.06, 0.22))
	draw_circle(Vector2(5.5, 6), 1.3, _c(Color("7a1f22")))
	draw_circle(Vector2(6.6, 7.6), 0.8, _c(Color("7a1f22")))

	# --- Çapraz palaska (fişeklik) + kemer ---
	draw_line(Vector2(-10, -7), Vector2(10, 12), outline_color, 6.0, true)
	draw_line(Vector2(-10, -7), Vector2(10, 12), _c(belt_color.lightened(0.18)), 3.6, true)
	for i in 4:
		var bp := Vector2(-6, -3).lerp(Vector2(7, 9.2), i / 3.0)
		draw_rect(Rect2(bp - Vector2(1.1, 1.4), Vector2(2.2, 2.8)), _c(buckle_color.darkened(0.1)))
	_shape(_rounded_rect(Rect2(-12, 12.5, 24, 4.5), 1.2), belt_color)
	_shape(_rounded_rect(Rect2(3.5, 12, 5.5, 5.5), 1.0), buckle_color)
	draw_rect(Rect2(5.0, 13.6, 2.5, 2.3), _c(buckle_color.darkened(0.45)))

	# --- Ön kol ---
	_limb(Vector2(7, -2), Vector2(12.5, 11.0 - swing * 2.6), 7.0, jacket_color, skin_color)

	# --- Kafa (zombilerle aynı oran: gövdeye göre normal boy) ---
	_shape(_rounded_rect(Rect2(0, -11, 7, 5), 1.5), skin_color.darkened(0.12))   # boyun
	draw_colored_polygon(DrawUtil.ellipse_points(Vector2(3, -8), 7.0, 2.2, 10), Color(0, 0, 0, 0.22))
	_circle(HEAD_C, HEAD_R, skin_color)
	# kulak (ince konturlu, yüzü karartmasın)
	draw_circle(Vector2(-1.5, -17.0), 2.6, _c(skin_color.darkened(0.12)))
	draw_circle(Vector2(-1.2, -17.0), 1.0, _c(skin_color.darkened(0.3)))
	# kısa dağınık saç (başın üstü ve arkası)
	_shape(PackedVector2Array([Vector2(-7, -15.5), Vector2(-9.5, -21), Vector2(-6, -28), Vector2(1, -32),
		Vector2(9, -31), Vector2(14.5, -26.5), Vector2(15.2, -23), Vector2(12, -25), Vector2(9, -23.2),
		Vector2(6, -25.5), Vector2(2.5, -23.5), Vector2(-0.5, -25), Vector2(-2.5, -20.5), Vector2(-4.5, -16)]), hair_color)
	draw_line(Vector2(-4, -27), Vector2(5, -29.5), _c(hair_color.lightened(0.25)), 1.4)   # saç parıltısı

	# --- Yüz: kararlı bakış ---
	for e in [[Vector2(7.0, -17.5), 2.1], [Vector2(12.3, -17.6), 1.85]]:
		draw_colored_polygon(DrawUtil.ellipse_points(e[0], e[1], e[1] * 0.8, 10), _c(Color("f4efe6")))
		draw_circle(e[0] + Vector2(0.6, 0.15), e[1] * 0.58, outline_color)
		draw_circle(e[0] + Vector2(0.95, -0.35), e[1] * 0.2, Color(1, 1, 1, 0.9))
	# kaşlar (içe doğru inen: kararlı)
	draw_line(Vector2(4.0, -21.6), Vector2(9.2, -20.4), outline_color, 2.3, true)
	draw_line(Vector2(10.6, -20.6), Vector2(14.8, -21.6), outline_color, 2.1, true)
	# ağız (burun çizgisi yok: kafa kenarından taşıp bulanık çıkıntı gibi görünüyordu)
	draw_colored_polygon(PackedVector2Array([Vector2(8.6, -13.9), Vector2(12.4, -14.3), Vector2(12.4, -13.5), Vector2(8.6, -13.2)]),
		_c(skin_color.darkened(0.55)))   # ağız: keskin, çene kenarının içinde
	# yanakta yara bandı
	draw_set_transform(origin + sc * Vector2(4.2, -12.6), -0.5 * signf(sc.x), sc)
	draw_rect(Rect2(-2.0, -0.9, 4.0, 1.8), _c(Color("efe0c0")))
	draw_rect(Rect2(-2.0, -0.9, 4.0, 1.8), Color(outline_color, 0.7), false, 0.6)
	draw_set_transform(origin, 0.0, sc)

	_draw_accessory(origin, sc)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Kol: kalın konturlu ceket kolu + el (zombi kollarıyla aynı çizim dili)
func _limb(shoulder: Vector2, hand: Vector2, thick: float, sleeve: Color, skin: Color) -> void:
	var cuff := shoulder.lerp(hand, 0.78)
	draw_line(shoulder, cuff, outline_color, thick + outline_width * 2.0 * 0.66, true)
	draw_line(shoulder, cuff, _c(sleeve), thick, true)
	draw_line(shoulder + Vector2(-thick * 0.18, 0), cuff + Vector2(-thick * 0.18, 0), _c(sleeve.lightened(0.18)), thick * 0.3, true)
	draw_circle(hand, thick * 0.55 + outline_width * 0.6, outline_color)
	draw_circle(hand, thick * 0.55, _c(skin))


## Aksesuarlar eski (büyük kafa) koordinatlarında tanımlı: kafa aksesuarları yeni kafaya ölçeklenerek çizilir.
func _draw_accessory(origin: Vector2, sc: Vector2) -> void:
	var col := accessory_color
	if accessory == CharacterData.Accessory.APRON:   # kasap önlüğü (kanlı) - gövdede
		_shape(PackedVector2Array([Vector2(-7, -5), Vector2(8, -5), Vector2(11, 18), Vector2(-10, 18)]), col)
		draw_line(Vector2(-7, -5), Vector2(-4, -11), outline_color, 1.8)
		draw_circle(Vector2(3, 5), 2.6, _c(Color("8c2a2a")))
		draw_circle(Vector2(-4, 11), 1.8, _c(Color("8c2a2a")))
		draw_circle(Vector2(6, 14), 1.4, _c(Color("8c2a2a")))
		return
	var k := HEAD_R / OLD_HEAD_R
	draw_set_transform(origin + sc * (HEAD_C - OLD_HEAD_C * k), 0.0, sc * k)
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
		CharacterData.Accessory.MINER_HELMET:   # madenci baretı + kafa lambası
			var dome := PackedVector2Array()
			for i in 13:
				var ang := PI + PI * i / 12.0
				dome.append(Vector2(1, -23) + Vector2(cos(ang) * 18.0, sin(ang) * 16.0))
			_shape(dome, col)
			_shape(PackedVector2Array([Vector2(-21, -24), Vector2(23, -24), Vector2(23, -20), Vector2(-21, -20)]), col.darkened(0.25))
			_circle(Vector2(12, -31), 4.5, Color("fff2a8"))
			draw_circle(Vector2(12, -31), 9.0, Color(1.0, 0.95, 0.6, 0.18))
		CharacterData.Accessory.TRAPPER_HAT:   # kürklü avcı şapkası, kulaklıklı
			_shape(PackedVector2Array([Vector2(-17, -22), Vector2(-14, -35), Vector2(0, -39), Vector2(14, -36), Vector2(18, -22)]), col)
			_shape(PackedVector2Array([Vector2(-19, -24), Vector2(-11, -24), Vector2(-11, -8), Vector2(-17, -6), Vector2(-20, -12)]), Color("d8c8a8"))
			_shape(PackedVector2Array([Vector2(-18, -25), Vector2(19, -25), Vector2(19, -21), Vector2(-18, -21)]), Color("d8c8a8"))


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
