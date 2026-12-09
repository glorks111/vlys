@tool
class_name ZombieVisual
extends EntityVisual
## Zombi türleri (kodla çizilen yer tutucular; sağa bakar, set_facing ile aynalanır).
## Tasarım birimi: radius 20 (ayaklar y≈+19, kafa tepesi y≈-28). Gerçek boyut radius ile ölçeklenir.
## Performans: animasyon 2 kare; yalnızca kare değişince yeniden çizilir, salınım düğüm konumuyla yapılır.
## (Görsel kendi position.y'sini kullandığı için bir taşıyıcı düğümün çocuğu olmalıdır.)

enum Species { RUNNER, CRAWLER, BLOATER, SPITTER, ARMORED, FATTY, BRUTE, CRUSHER, PATIENT_ZERO,
	SCREAMER, RIOT, DIGGER, LEECH, GHOST, DOG,
	TANKER, BILE, CHEF, MOTHER, APEX,   ## boss'lar: İtfaiyeci, Asit Kusan, Kasap Şefi, Nekro-Parazit, Kıyamet Lordu
	HIVE, SHADE, ROTTANK }   ## sonsuz boss'ları: Kovan Titanı, Gölge İkiz, Çürümüş Tank

const SKIN := Color("9db38a")
const SKIN_DARK := Color("7d9470")
const BLOOD := Color("7a1f22")
const EYE_GLOW := Color("ffe45c")
const MOUTH := Color("3a1418")
const BAKE := 2.0   ## atlas çözünürlük katı (yakınlaştırmada keskin kalsın); büyük zombilerde azalır


## Atlas hücresi piksel boyutu sınırlı kalsın: küçük zombiler 2x, büyükler (boss) ~1x
## Atlas için boy kademesi (%6 adım)
static func quant_radius(r: float) -> float:
	r = maxf(r, 2.0)
	return pow(1.06, roundf(log(r) / log(1.06)))


static func bake_scale(r: float) -> float:
	return clampf(64.0 / maxf(r, 1.0), 1.0, BAKE)
const PREMULT := preload("res://src/core/premult_material.tres")

@export var species: Species = Species.RUNNER:
	set(v): species = v; refresh()
@export var radius: float = 20.0:
	set(v): radius = v; refresh()
@export var main_color: Color = Color("5a6b8a"):   ## kıyafet rengi
	set(v): main_color = v; refresh()
@export var outline_width: float = 3.0:
	set(v): outline_width = v; refresh()

var lift: float = 0.0   ## boss sıçraması: görseli yukarı kaldırır
var scream: float = 0.0   ## çığlıkçı: ağız açıklığı / ses halkası (0..1)
var _frame: int = 0
var _anim_t: float = 0.0
var _bob_t: float = 0.0
var _w: float = 3.0   # ölçeğe göre çizgi kalınlığı
var _ol: Color = Color("1c1418")
var _ci: CanvasItem = self   # o an çizilen atlas hücresi
var _sprite: Sprite2D
var _cells: Array = []
var _bake: float = 1.0
var baking: bool = false   ## true: yalnızca atlasa çizim yapan yardımcı örnek
var _retry_t: float = 0.0  # atlas yeni dolduysa geçici hücre alındı: bu süre sonra yeniden dene


func _ready() -> void:
	if baking:
		set_process(false)
		visible = false
		return
	_anim_t = randf()
	_bob_t = randf() * TAU
	use_flash_material = true
	base_material = PREMULT
	material = base_material
	# Performans: iki animasyon karesi (gölge dahil) SpriteBaker atlasına BİR KEZ çizilir; burada
	# yalnızca atlas bölgesi gösterilir. Tüm zombiler aynı dokuyu paylaştığı için toplu çizilir.
	_sprite = Sprite2D.new()
	_sprite.use_parent_material = true
	add_child(_sprite)
	SpriteBaker.atlas_reset.connect(refresh)
	refresh()


## Görünümü etkileyen bir şey değişince (tür, renk, boyut) atlas hücrelerini yeniden seçer
func refresh() -> void:
	if baking or _sprite == null:
		queue_redraw()
		return
	# Performans: boy %6'lık kademelere yuvarlanır, aradaki fark sprite ölçeğiyle verilir. Eskiden her 0,1 px
	# boy farkı ayrı atlas hücresiydi; sonsuz modda atlas sürekli dolup yeniden çiziliyordu (takılma).
	var rq := quant_radius(radius)
	var key := "z|%d|%s|%d|%.1f|%d" % [species, main_color.to_html(), roundi(rq * 10.0), outline_width, int(DrawUtil.shading)]
	var bs := bake_scale(rq)
	var half := Vector2(rq * 2.2 + 8.0, rq * 2.4 + 8.0) * bs
	_cells.clear()
	_retry_t = 0.0
	for i in 2:
		var k := key + "|%d" % i
		var c: Dictionary = SpriteBaker.cached(k)
		if c.is_empty():
			var painter := ZombieVisual.new()
			painter.baking = true
			painter.species = species
			painter.main_color = main_color
			painter.radius = rq
			painter.outline_width = outline_width
			c = SpriteBaker.cell(k, half, painter.bake_paint.bind(i, bs), painter)
		if c.is_empty():   # atlas boş ve dolu olamaz; yine de güvenli taraf
			_retry_t = 0.5
			c = {"tex": null, "rect": Rect2()}
		elif c.get("fallback", false):
			_retry_t = 2.2
		_cells.append(c)
	SpriteBaker.apply(_sprite, _cells[_frame])
	_sprite.scale = Vector2(facing, 1.0) * (radius / rq) / bs
	queue_redraw()


## Yön, sprite'ın yatay ölçeğiyle aynalanır: yeniden çizim gerekmez
func set_facing(dir_x: float) -> void:
	if dir_x != 0.0 and signf(dir_x) != facing:
		facing = signf(dir_x)
		if _sprite:
			_sprite.scale.x = facing * absf(_sprite.scale.y)
		if scream > 0.0:
			queue_redraw()


## Atlas hücresine çizim (SpriteBaker çağırır): gölge + gövde, BAKE kat çözünürlükte
func bake_paint(ci: Node2D, frame: int, bs: float) -> void:
	_ci = ci
	_frame = frame
	_bake = bs
	var k := radius / 20.0 * bs
	var sh := 1.0 if species != Species.GHOST else 0.5
	DrawUtil.soft_shadow(ci, Vector2(0, 19) * k, (16.0 if species != Species.CRAWLER else 19.0) * k, 4.8 * k, sh)
	_render_body()
	_ci = self


## Canlı çizim yalnızca çığlıkçının ses halkaları için (atlas karesinin üstünde)
func _draw() -> void:
	if baking or scream <= 0.0:
		return
	var k := radius / 20.0
	for i in 3:
		var rr := (14.0 + i * 9.0 + scream * 10.0) * k
		var c := Vector2(10.0 * facing, -18.0) * k
		var a0 := -0.7 if facing > 0.0 else PI - 0.7
		draw_arc(c, rr, a0, a0 + 1.4, 10, Color(1, 0.4, 0.85, 0.8 * scream), 2.0)


func _process(delta: float) -> void:
	if _retry_t > 0.0:
		_retry_t -= delta
		if _retry_t <= 0.0:
			refresh()
	_anim_t += delta
	var interval := 0.14 if species in [Species.RUNNER, Species.DOG, Species.LEECH] else (0.26 if species == Species.CRAWLER else 0.2)
	if _anim_t >= interval:
		_anim_t -= interval
		_frame = 1 - _frame
		if _cells.size() == 2:
			_sprite.region_rect = _cells[_frame].rect
	_bob_t += delta * 7.0
	match species:
		Species.CRAWLER, Species.LEECH:
			position.y = 0.0
		Species.GHOST:
			position.y = sin(_bob_t * 0.5) * 4.0 - 4.0
		Species.FATTY, Species.BLOATER:
			position.y = sin(_bob_t * 0.6) * 1.2
		_:
			position.y = -absf(sin(_bob_t)) * 1.6
	position.y -= lift


func _render_body() -> void:
	var k0 := radius / 20.0
	var k := k0 * _bake
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	# Adım karesine göre hafif squash & stretch (ayak hizası y=19 sabit kalır)
	var st := 0.0 if species in [Species.CRAWLER, Species.LEECH, Species.GHOST] else (0.035 if _frame == 0 else -0.035)
	_ci.draw_set_transform(Vector2(0, 19.0 * k * -st), 0.0, Vector2(k * (1.0 - st * 0.8), k * (1.0 + st)))
	_w = outline_width / k0
	match species:
		Species.RUNNER: _draw_runner()
		Species.CRAWLER: _draw_crawler()
		Species.BLOATER: _draw_bloater()
		Species.SPITTER: _draw_spitter()
		Species.ARMORED: _draw_armored()
		Species.FATTY: _draw_fatty()
		Species.BRUTE: _draw_brute()
		Species.CRUSHER: _draw_crusher()
		Species.PATIENT_ZERO: _draw_patient_zero()
		Species.SCREAMER: _draw_screamer()
		Species.RIOT: _draw_riot()
		Species.DIGGER: _draw_digger()
		Species.LEECH: _draw_leech()
		Species.GHOST: _draw_ghost()
		Species.DOG: _draw_dog()
		Species.TANKER: _draw_tanker()
		Species.BILE: _draw_bile()
		Species.CHEF: _draw_chef()
		Species.MOTHER: _draw_mother()
		Species.APEX: _draw_apex()
		Species.HIVE: _draw_hive()
		Species.SHADE: _draw_shade()
		Species.ROTTANK: _draw_rottank()
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------- Türler ----------------

## Çığlıkçı: sıska, uzun boyunlu, kocaman açık ağız; bağırırken ses halkaları
func _draw_screamer() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f, main_color.darkened(0.45), 0.85)
	_arm(Vector2(-3, -4), Vector2(12, -18 + f), 4.5)
	_torso(Rect2(-7, -8, 13, 19), main_color, true)
	_ci.draw_line(Vector2(1, -8), Vector2(4, -16), _ol, 6.0 + _w)
	_head(Vector2(4, -21), 9.0, -0.15, true, Color("ff6ad8"))
	_ell(Vector2(9, -18), 4.0, 3.0 + scream * 4.0, MOUTH)
	_arm(Vector2(1, -4), Vector2(16, -20 - f), 4.5)
	if scream > 0.0:
		for i in 3:
			var rr := 14.0 + i * 9.0 + scream * 10.0
			_ci.draw_arc(Vector2(10, -18), rr, -0.7, 0.7, 10, Color(1, 0.4, 0.85, 0.8 * scream), 2.0)


## Kalkanlı polis: çevik kuvvet kalkanı + kask
func _draw_riot() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.7, Color("1e2430"), 1.1)
	_arm(Vector2(-5, -5), Vector2(-12, 4 + f), 6.0)
	_torso(Rect2(-10, -9, 19, 21), Color("27324a"), false)
	_shape(PackedVector2Array([Vector2(-8, -2), Vector2(7, -2), Vector2(7, 2), Vector2(-8, 2)]), Color("c8b040"), false)
	_head(Vector2(3, -18), 9.5, 0.0)
	_shape(PackedVector2Array([Vector2(-7, -22), Vector2(-4, -29), Vector2(9, -29), Vector2(13, -22), Vector2(13, -18), Vector2(-7, -18)]), Color("1e2638"))
	_shape(PackedVector2Array([Vector2(6, -22), Vector2(13, -22), Vector2(13, -16), Vector2(6, -16)]), Color(0.6, 0.75, 0.9, 0.6))
	# kalkan (önde)
	_shape(PackedVector2Array([Vector2(13, -26), Vector2(22, -24), Vector2(23, 14), Vector2(14, 17)]), Color(0.55, 0.65, 0.75, 0.85))
	_ci.draw_line(Vector2(15, -18), Vector2(21, -17), _c(Color(1, 1, 1, 0.7)), 2.0)
	_ci.draw_line(Vector2(15, -6), Vector2(21, -5), _c(Color(0.1, 0.1, 0.1, 0.6)), 2.0)


## Kazıcı: toprağa bulanmış, pençe elli, sırtında kazma
func _draw_digger() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f, Color("4a3424"), 1.0)
	_ci.draw_line(Vector2(-12, -18), Vector2(4, 4), _ol, 5.0 + _w)
	_ci.draw_line(Vector2(-12, -18), Vector2(4, 4), _c(Color("6a4a2a")), 3.5)
	_shape(PackedVector2Array([Vector2(-17, -20), Vector2(-7, -16), Vector2(-9, -12)]), Color("8a8a90"))
	_torso(Rect2(-9, -8, 17, 19), main_color, true)
	for p in [Vector2(-4, -2), Vector2(4, 4), Vector2(-2, 7)]:
		_circ(p, 2.4, Color("5a4028"))
	_head(Vector2(4, -17), 9.5, 0.1)
	_circ(Vector2(0, -22), 3.0, Color("5a4028"))
	_arm(Vector2(2, -4), Vector2(20, 2 - f * 2.0), 6.0)
	for k in 3:
		_ci.draw_line(Vector2(20, 2 - f * 2.0), Vector2(25, -2 + k * 3.0 - f * 2.0), _c(Color("e0d8c0")), 2.0)


## Sülük zombi: yerde sürünen, yapışkan, kırmızı ağızlı küçük yaratık
func _draw_leech() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		var r := 12.0 + sin(a * 3.0 + f) * 2.0
		pts.append(Vector2(cos(a) * r * 1.3, 8.0 + sin(a) * r * 0.7))
	_shape(pts, main_color)
	for x in [-8.0, -2.0, 4.0]:
		_ci.draw_line(Vector2(x, 2), Vector2(x + 2, 14), _c(main_color.darkened(0.35)), 2.0)
	_circ(Vector2(14, 7), 6.0, Color("b02a3a"))
	for k in 5:
		var a := TAU * k / 5.0
		_ci.draw_line(Vector2(14, 7) + Vector2.from_angle(a) * 2.0, Vector2(14, 7) + Vector2.from_angle(a) * 5.0, _c(Color("f0e0d0")), 1.4)
	_circ(Vector2(8, 1), 2.0, EYE_GLOW)


## Hayalet zombi: yarı saydam, yerden süzülen, alt kısmı dalgalı
func _draw_ghost() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var pts := PackedVector2Array([Vector2(-11, -10), Vector2(10, -10), Vector2(12, 8)])
	for i in 6:
		pts.append(Vector2(12 - i * 4.6, 14 + (3.0 if (i + int(f > 0)) % 2 == 0 else -1.0)))
	pts.append(Vector2(-13, 8))
	_ci.draw_colored_polygon(pts, Color(main_color, 0.55))
	_ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.85, 0.95, 1.0, 0.7), 2.0, true)
	_arm(Vector2(2, -6), Vector2(20, -8 + f * 2.0), 4.5)
	_ci.draw_circle(Vector2(3, -19), 10.0, Color(0.85, 0.92, 1.0, 0.6))
	_ci.draw_circle(Vector2(0, -20), 2.6, Color(0.5, 0.9, 1.0))
	_ci.draw_circle(Vector2(7, -20), 2.6, Color(0.5, 0.9, 1.0))
	_ci.draw_line(Vector2(0, -13), Vector2(8, -13), Color(0.2, 0.25, 0.3, 0.7), 2.0)


## Zombi köpek: dört ayaklı, alçak, hızlı
func _draw_dog() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	for lx in [-11.0, -6.0, 6.0, 11.0]:
		var sw := f * (2.5 if lx < 0 else -2.5)
		_ci.draw_line(Vector2(lx, 6), Vector2(lx + sw, 16), _ol, 4.0 + _w)
		_ci.draw_line(Vector2(lx, 6), Vector2(lx + sw, 16), _c(main_color.darkened(0.2)), 4.0)
	_ell(Vector2(0, 4), 15.0, 7.5, main_color)
	_ci.draw_line(Vector2(-14, 2), Vector2(-21, -4 + f * 2.0), _ol, 3.0 + _w)
	_ci.draw_line(Vector2(-14, 2), Vector2(-21, -4 + f * 2.0), _c(main_color), 3.0)
	_blood_spots([Vector2(-4, 3), Vector2(4, 6)])
	for k in 3:
		_ci.draw_line(Vector2(-6 + k * 4, -1), Vector2(-5 + k * 4, 6), _c(Color(0.95, 0.85, 0.85, 0.7)), 1.2)   # kaburga
	_shape(PackedVector2Array([Vector2(10, -6), Vector2(16, -9), Vector2(25, -4), Vector2(25, 1), Vector2(14, 3)]), main_color.lightened(0.05))
	_shape(PackedVector2Array([Vector2(12, -7), Vector2(13, -14), Vector2(17, -9)]), main_color.darkened(0.2))
	_ci.draw_circle(Vector2(18, -5), 1.8, _c(EYE_GLOW))
	_ci.draw_line(Vector2(19, 0), Vector2(25, 0), _c(MOUTH), 2.0)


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
	_ci.draw_set_transform(Vector2.ZERO, 0.25, Vector2(radius / 20.0 * _bake, radius / 20.0 * _bake))   # kambur
	_torso(Rect2(-9, -7, 16, 17), main_color, true)
	_circ(Vector2(8, -9), 7.0, Color("b8e05a"))     # şişmiş asit kesesi
	_circ(Vector2(10, -11), 2.0, Color("e8ff9a"))
	_head(Vector2(4, -18), 9.0, 0.0, true)
	# salya / asit damlası
	_ci.draw_line(Vector2(13, -11), Vector2(14, -4 + f), _c(Color("8fe03a")), 2.4)
	_ci.draw_circle(Vector2(14, -3 + f), 2.2, _c(Color("8fe03a")))
	_ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(radius / 20.0 * _bake, radius / 20.0 * _bake))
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
	_ci.draw_colored_polygon(PackedVector2Array([Vector2(4, -20), Vector2(15, -20), Vector2(15, -13), Vector2(5, -13)]), Color(0.55, 0.75, 0.9, 0.45))
	_ci.draw_polyline(PackedVector2Array([Vector2(4, -20), Vector2(15, -20), Vector2(15, -13), Vector2(5, -13), Vector2(4, -20)]), _ol, _w * 0.7)
	_arm(Vector2(3, -5), Vector2(20, -3 - f * 2.0), 7.0)


func _draw_fatty() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.5, main_color.darkened(0.4), 0.85)
	_arm(Vector2(-10, -6), Vector2(4, 2 + f), 7.0)
	_ell(Vector2(0, 2), 17.0, 16.0, Color("a9ad6e"))   # dev göbek
	# parlayan damarlar (patlamak üzere)
	var glow := Color("ff8a3d")
	for vein in [[Vector2(-8, -4), Vector2(-2, 2), Vector2(-6, 9)], [Vector2(6, -6), Vector2(3, 3), Vector2(9, 8)], [Vector2(0, 10), Vector2(4, 14)]]:
		_ci.draw_polyline(PackedVector2Array(vein), _c(glow), 2.0, true)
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
	_ci.draw_line(Vector2(-6, -6), Vector2(4, 2), _c(MOUTH), 1.6)
	for i in 4:
		var p := Vector2(-6, -6).lerp(Vector2(4, 2), (i + 0.5) / 4.0)
		_ci.draw_line(p + Vector2(-2, 2), p + Vector2(2, -2), _c(MOUTH), 1.2)
	_blood_spots([Vector2(6, -2), Vector2(-8, 3)])
	_head(Vector2(3, -20), 9.0, 0.0, false, Color("ff4040"))
	# dev kol + yumruk
	_arm(Vector2(4, -7), Vector2(22, 2 - f * 2.0), 10.0)
	_circ(Vector2(23, 3 - f * 2.0), 7.0, SKIN_DARK)


## Boss: Ezici — beton bloklu yumruklar, zincirler, inşaat bareti parçası, sırtında demir çubuklar
func _draw_crusher() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	# sırttan çıkan inşaat demirleri
	for rb in [[Vector2(-10, -10), Vector2(-17, -27)], [Vector2(-5, -12), Vector2(-8, -31)], [Vector2(-13, -4), Vector2(-24, -16)]]:
		_ci.draw_line(rb[0], rb[1], _ol, 3.6 + _w, true)
		_ci.draw_line(rb[0], rb[1], _c(Color("8a5a3a")), 2.6, true)
	_legs(f * 0.6, main_color.darkened(0.35), 1.4)
	# arka kol + beton yumruk
	_arm(Vector2(-9, -8), Vector2(-17, 6 + f * 2.0), 10.0)
	_shape(PackedVector2Array([Vector2(-24, 2 + f * 2.0), Vector2(-11, 1 + f * 2.0), Vector2(-10, 13 + f * 2.0), Vector2(-25, 14 + f * 2.0)]), Color("8d8f92"))
	# kambur dev gövde
	_shape(PackedVector2Array([Vector2(-15, -14), Vector2(8, -17), Vector2(16, -8), Vector2(15, 10), Vector2(-14, 12), Vector2(-18, -2)]), SKIN_DARK)
	_shape(PackedVector2Array([Vector2(-14, 4), Vector2(15, 3), Vector2(15, 12), Vector2(-14, 12)]), main_color)   # parçalanmış tulum
	# göğüste zincir
	for i in 6:
		var p := Vector2(-12, -12).lerp(Vector2(14, 4), float(i) / 5.0)
		_ci.draw_arc(p, 2.4, 0.0, TAU, 8, _c(Color("b9bcc0")), 1.6, true)
	_ci.draw_line(Vector2(-4, -4), Vector2(6, -10), _c(MOUTH), 1.6)   # dikiş
	_blood_spots([Vector2(9, -2), Vector2(-7, 6), Vector2(2, 9)])
	# küçük kafa (gövdeye gömülü) + baret parçası
	_head(Vector2(6, -18), 7.5, 0.0, true, Color("ff4040"))
	_shape(PackedVector2Array([Vector2(-1, -23), Vector2(11, -26), Vector2(14, -21), Vector2(0, -20)]), Color("e0b02e"))
	# ön kol: kocaman beton blok yumruk
	_arm(Vector2(8, -8), Vector2(20, 2 - f * 2.0), 11.0)
	_shape(PackedVector2Array([Vector2(15, -5 - f * 2.0), Vector2(31, -6 - f * 2.0), Vector2(32, 10 - f * 2.0), Vector2(14, 11 - f * 2.0)]), Color("9a9c9f"))
	_ci.draw_line(Vector2(18, 2 - f * 2.0), Vector2(29, 0 - f * 2.0), _c(Color("6e7073")), 1.4)
	_ci.draw_line(Vector2(22, -5 - f * 2.0), Vector2(20, 10 - f * 2.0), _c(Color("8a5a3a")), 1.6)   # demir


## Final boss: Sıfır Hasta — hastane önlüğü, serum hortumları, yeşil parlayan irinli kabarcıklar, açık beyin
func _draw_patient_zero() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var toxic := Color("8fe03a")
	# arkada sürüklenen serum askısı
	_ci.draw_line(Vector2(-16, 18), Vector2(-16, -30), _ol, 3.0 + _w, true)
	_ci.draw_line(Vector2(-16, 18), Vector2(-16, -30), _c(Color("b9bcc0")), 2.0, true)
	_shape(PackedVector2Array([Vector2(-21, -30), Vector2(-11, -30), Vector2(-12, -21), Vector2(-20, -21)]), Color(0.55, 0.95, 0.35, 0.9))
	_legs(f * 0.5, Color("6d7a63"), 1.1)
	_arm(Vector2(-8, -8), Vector2(-14, 6 + f * 1.5), 6.5)
	# hastane önlüğü (açık mavi, lekeli, yırtık)
	_torso(Rect2(-12, -13, 24, 27), Color("8fb0bf"), true)
	for sp in [Vector2(-5, -4), Vector2(5, 6), Vector2(-2, 9)]:
		_ci.draw_circle(sp, 3.2, _c(Color(0.45, 0.6, 0.2)))
	# irinli kabarcıklar
	for b in [Vector2(7, -8), Vector2(-8, 2), Vector2(9, 3), Vector2(-3, -10)]:
		_circ(b, 3.0, toxic)
		_ci.draw_circle(b + Vector2(-0.8, -0.8), 1.0, Color(1, 1, 1, 0.7))
	# serum hortumu koldan askıya
	_ci.draw_polyline(PackedVector2Array([Vector2(10, -4), Vector2(2, -24), Vector2(-8, -28), Vector2(-15, -24)]), _c(Color(0.75, 0.9, 0.6, 0.8)), 1.6, true)
	# kafa: açık kafatası, yeşil parlayan beyin
	_head(Vector2(2, -21), 8.5, 0.15, true, toxic)
	_ell(Vector2(0, -28), 6.5, 3.6, Color("d98aa0"))
	_ci.draw_line(Vector2(-3, -29), Vector2(1, -27), _c(Color("a85a70")), 1.2)
	_ci.draw_line(Vector2(2, -30), Vector2(4, -27), _c(Color("a85a70")), 1.2)
	_arm(Vector2(8, -7), Vector2(18, -1 - f * 1.5), 6.5)
	# uzun parmaklı pençe
	for k in 3:
		_ci.draw_line(Vector2(18, -1 - f * 1.5), Vector2(24, -4 + k * 3.0 - f * 1.5), _ol, 2.2 + _w, true)
		_ci.draw_line(Vector2(18, -1 - f * 1.5), Vector2(24, -4 + k * 3.0 - f * 1.5), _c(SKIN), 2.0, true)


## Boss: Zırhlı İtfaiyeci — reflektör şeritli itfaiye montu, kırmızı kask, sırtta oksijen tüpü, yangın baltası
func _draw_tanker() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var coat := main_color
	# sırtta oksijen tüpü
	_shape(PackedVector2Array([Vector2(-19, -14), Vector2(-11, -15), Vector2(-10, 8), Vector2(-19, 8)]), Color("c0c4c8"))
	_ci.draw_line(Vector2(-15, -15), Vector2(-15, -19), _ol, 3.0 + _w)
	_legs(f * 0.6, Color("3a3326"), 1.35)
	_arm(Vector2(-8, -8), Vector2(-14, 6 + f * 2.0), 9.0)
	# kalın mont + reflektör şeritler
	_shape(PackedVector2Array([Vector2(-14, -13), Vector2(11, -14), Vector2(15, -6), Vector2(15, 13), Vector2(-14, 13)]), coat)
	for y in [0.0, 8.0]:
		_ci.draw_rect(Rect2(-13, y, 27, 3.2), _c(Color("e8e070")))
		_ci.draw_rect(Rect2(-13, y + 1.0, 27, 1.0), _c(Color("f8f8d0")))
	_ci.draw_line(Vector2(2, -13), Vector2(2, 13), _c(coat.darkened(0.45)), 1.4)   # fermuar
	_blood_spots([Vector2(8, -6), Vector2(-6, 5)])
	# kafa + kırmızı itfaiye kaskı (arka siperlikli)
	_head(Vector2(4, -20), 8.5, 0.0, true, Color("ff4040"))
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(Vector2(4, -22) + Vector2(cos(a) * 11.0, sin(a) * 9.5))
	dome.append(Vector2(15, -20))
	dome.append(Vector2(-11, -18))
	_shape(dome, Color("c8323c"))
	_ci.draw_circle(Vector2(5, -27), 2.6, _c(Color("ffd84a")))   # kask amblemi
	_ci.draw_rect(Rect2(6, -21, 10, 2.2), _c(Color(0.55, 0.75, 0.9, 0.7)))   # vizör
	# ön kol + yangın baltası
	_arm(Vector2(8, -8), Vector2(19, 0 - f * 2.0), 9.0)
	_ci.draw_line(Vector2(17, 8 - f * 2.0), Vector2(23, -22 - f * 2.0), _ol, 3.6 + _w, true)
	_ci.draw_line(Vector2(17, 8 - f * 2.0), Vector2(23, -22 - f * 2.0), _c(Color("8a5a3a")), 3.0, true)
	_shape(PackedVector2Array([Vector2(21, -24 - f * 2.0), Vector2(33, -26 - f * 2.0), Vector2(31, -14 - f * 2.0), Vector2(22, -17 - f * 2.0)]), Color("c8323c"))
	_ci.draw_line(Vector2(33, -26 - f * 2.0), Vector2(31, -14 - f * 2.0), _c(Color("e8e8e8")), 1.6)


## Boss: Asit Kusan Mutant — şişmiş yeşil safra kesesi gövde, damlayan ağız, sırtta kabarcık keseleri
func _draw_bile() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var bile := Color("8fe03a")
	_legs(f * 0.4, Color("4a5a36"), 1.2)
	_arm(Vector2(-10, -6), Vector2(-17, 7 + f), 7.0)
	# dev şişkin gövde (yarı saydam yeşil safra)
	_ell(Vector2(-1, 0), 18.0, 17.0, main_color)
	_ell(Vector2(1, 3), 12.0, 10.0, Color(0.6, 0.9, 0.25, 0.9))
	for b in [Vector2(-12, -10), Vector2(-15, 0), Vector2(-9, 9), Vector2(8, -12)]:
		_circ(b, 4.2, bile)
		_ci.draw_circle(b + Vector2(-1.2, -1.2), 1.4, Color(1, 1, 1, 0.75))
	# damarlar
	for vein in [[Vector2(-4, -8), Vector2(2, -2), Vector2(-2, 6)], [Vector2(6, -4), Vector2(10, 4)]]:
		_ci.draw_polyline(PackedVector2Array(vein), _c(Color("3f6b1a")), 1.6, true)
	# küçük kafa, kocaman açık çene, akan asit
	_head(Vector2(6, -18), 7.5, 0.1, true, bile)
	_shape(PackedVector2Array([Vector2(7, -14), Vector2(15, -13), Vector2(13, -6), Vector2(8, -8)]), Color("3a1418"))
	_ci.draw_line(Vector2(11, -7), Vector2(11, 0 + f), _c(bile), 2.4, true)
	_ci.draw_circle(Vector2(11, 1 + f), 1.8, _c(bile))
	_arm(Vector2(9, -6), Vector2(18, 4 - f), 7.0)


## Boss: Kasap Şefi — aşçı şapkası, kanlı önlük, iki dev satır
func _draw_chef() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.9, Color("3a3a40"), 1.2)
	_arm(Vector2(-8, -8), Vector2(-17, 2 + f * 2.0), 8.0)
	# arka satır
	_shape(PackedVector2Array([Vector2(-27, -6 + f * 2.0), Vector2(-15, -5 + f * 2.0), Vector2(-15, 4 + f * 2.0), Vector2(-27, 6 + f * 2.0)]), Color("c8ccd2"))
	# beyaz ceket + kanlı önlük
	_torso(Rect2(-12, -12, 24, 25), Color("e8e4da"), false)
	_shape(PackedVector2Array([Vector2(-8, -4), Vector2(9, -4), Vector2(11, 14), Vector2(-10, 14)]), main_color)
	_blood_spots([Vector2(-3, 2), Vector2(5, 7), Vector2(-6, 10), Vector2(2, -2)])
	for b in [Vector2(-5, -8), Vector2(-5, -3)]:
		_ci.draw_circle(b, 1.2, _c(Color("2a2a2a")))   # düğmeler
	# kafa + şişkin aşçı şapkası
	_head(Vector2(3, -20), 9.0, 0.0, true, Color("ff4040"))
	_ell(Vector2(2, -32), 10.0, 6.5, Color("f4f0e6"))
	_shape(PackedVector2Array([Vector2(-6, -30), Vector2(10, -30), Vector2(10, -26), Vector2(-6, -26)]), Color("f4f0e6"))
	_ci.draw_line(Vector2(-5, -27), Vector2(9, -27), _c(Color("a85a5a")), 1.2)
	# ön satır (kalkık)
	_arm(Vector2(8, -8), Vector2(18, -6 - f * 2.0), 8.0)
	_ci.draw_line(Vector2(18, -6 - f * 2.0), Vector2(20, -12 - f * 2.0), _ol, 3.4 + _w, true)
	_shape(PackedVector2Array([Vector2(14, -26 - f * 2.0), Vector2(29, -27 - f * 2.0), Vector2(30, -13 - f * 2.0), Vector2(15, -12 - f * 2.0)]), Color("d8dce2"))
	_ci.draw_line(Vector2(29, -27 - f * 2.0), Vector2(30, -13 - f * 2.0), _c(Color("ffffff")), 1.4)
	_ci.draw_circle(Vector2(18, -22 - f * 2.0), 1.6, _c(Color("4a4a4a")))
	_ci.draw_circle(Vector2(27, -16 - f * 2.0), 2.0, _c(BLOOD))


## Boss: Nekro-Parazit (Sürü Anası) — soluk şişkin gövde, sırtta yumurta keseleri, göğüsten çıkan dokunaçlar
func _draw_mother() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var flesh := main_color
	# sırttaki yumurta keseleri
	for e in [[Vector2(-15, -14), 6.0], [Vector2(-19, -3), 5.0], [Vector2(-9, -20), 4.5]]:
		_circ(e[0], e[1], Color("d8c890"))
		_ci.draw_circle(e[0] + Vector2(1, 1), e[1] * 0.45, _c(Color("7a5a2a")))
	_legs(f * 0.5, flesh.darkened(0.4), 1.25)
	# dokunaçlar (alt)
	for t in [[Vector2(-6, 8), Vector2(-14, 16 + f * 2.0)], [Vector2(6, 8), Vector2(15, 15 - f * 2.0)]]:
		_ci.draw_line(t[0], t[1], _ol, 4.0 + _w, true)
		_ci.draw_line(t[0], t[1], _c(Color("b86a7a")), 4.0, true)
	_ell(Vector2(0, -1), 16.0, 15.0, flesh)
	# göğüste açık yarık ve içindeki parazit gözleri
	_ell(Vector2(3, 0), 6.0, 8.0, Color("5a1a2a"))
	for e in [Vector2(2, -3), Vector2(5, 2), Vector2(1, 4)]:
		_ci.draw_circle(e, 1.6, _c(Color("ffe45c")))
	_blood_spots([Vector2(-9, 4), Vector2(10, -6)])
	# taç gibi kemik dikenleri + kafa
	_head(Vector2(4, -19), 8.0, 0.1, true, Color("c060ff"))
	for i in 5:
		var a := PI + 0.35 + i * 0.6
		var base := Vector2(4, -21) + Vector2(cos(a), sin(a)) * 7.5
		_shape(PackedVector2Array([base + Vector2(-1.8, 0), base + Vector2(cos(a), sin(a)) * 7.0, base + Vector2(1.8, 0)]), Color("e8e0c8"))
	_arm(Vector2(9, -6), Vector2(19, 2 - f), 7.0)
	for k in 3:
		_ci.draw_line(Vector2(19, 2 - f), Vector2(25, -2 + k * 3.0 - f), _ol, 2.2 + _w, true)
		_ci.draw_line(Vector2(19, 2 - f), Vector2(25, -2 + k * 3.0 - f), _c(Color("e8e0c8")), 2.0, true)


## Final boss: Kıyamet Lordu — tüm boss'ların karışımı: zırh plakaları, kemik taç, asit keseleri, satır kol, yanan gözler
func _draw_apex() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	# sırttan çıkan kemik kanatlar / dikenler
	for rb in [[Vector2(-10, -12), Vector2(-24, -34)], [Vector2(-4, -15), Vector2(-10, -38)], [Vector2(-14, -4), Vector2(-30, -18)]]:
		_ci.draw_line(rb[0], rb[1], _ol, 4.6 + _w, true)
		_ci.draw_line(rb[0], rb[1], _c(Color("e8e0c8")), 3.6, true)
	_legs(f * 0.7, Color("2a1a22"), 1.5)
	_arm(Vector2(-9, -8), Vector2(-20, 4 + f * 2.0), 11.0)
	# asit keseli arka kol
	_circ(Vector2(-21, 5 + f * 2.0), 5.0, Color("8fe03a"))
	# dev gövde: koyu et + zırh plakaları
	_shape(PackedVector2Array([Vector2(-16, -16), Vector2(10, -19), Vector2(18, -8), Vector2(16, 12), Vector2(-15, 13), Vector2(-19, -2)]), main_color)
	for y in [-10.0, -2.0, 6.0]:
		_shape(PackedVector2Array([Vector2(-11, y), Vector2(11, y - 1), Vector2(10, y + 4.5), Vector2(-10, y + 5)]), Color("4a4f5a"))
	# göğüste yanan çekirdek
	_ci.draw_circle(Vector2(2, -4), 5.5, _c(Color("ff4a2a")))
	_ci.draw_circle(Vector2(2, -4), 3.0, _c(Color("ffd84a")))
	_blood_spots([Vector2(-8, 8), Vector2(12, 4)])
	# kafa + kemik taç
	_head(Vector2(6, -21), 9.0, 0.0, true, Color("ff2a2a"))
	for i in 5:
		var a := PI + 0.3 + i * 0.63
		var base := Vector2(6, -23) + Vector2(cos(a), sin(a)) * 8.5
		_shape(PackedVector2Array([base + Vector2(-2, 0), base + Vector2(cos(a), sin(a)) * 10.0, base + Vector2(2, 0)]), Color("f0e8d0"))
	# ön kol: satır-pençe
	_arm(Vector2(9, -8), Vector2(22, -2 - f * 2.0), 11.0)
	_shape(PackedVector2Array([Vector2(20, -10 - f * 2.0), Vector2(38, -14 - f * 2.0), Vector2(36, 2 - f * 2.0), Vector2(21, 4 - f * 2.0)]), Color("b8bcc4"))
	_ci.draw_line(Vector2(38, -14 - f * 2.0), Vector2(36, 2 - f * 2.0), _c(Color("ffffff")), 1.6)
	_ci.draw_circle(Vector2(30, -4 - f * 2.0), 2.2, _c(BLOOD))


# ---------------- Parçalar ----------------

## Sonsuz boss: Kovan Titanı — dev şişkin gövde, içinden zombi kolları ve delikler (kovan) çıkar
func _draw_hive() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	_legs(f * 0.4, main_color.darkened(0.45), 1.6)
	# kovan gövde: üst üste şişkin ur katmanları
	_ell(Vector2(-2, 0), 19.0, 17.0, main_color)
	_ell(Vector2(-9, -10), 10.0, 9.0, main_color.lightened(0.08))
	_ell(Vector2(8, -9), 9.0, 8.0, main_color.darkened(0.08))
	# petek delikleri, içlerinde parlayan gözler
	for h in [[Vector2(-8, -2), 3.6], [Vector2(2, 4), 3.0], [Vector2(-12, 7), 2.6], [Vector2(9, -2), 2.8], [Vector2(-3, -12), 2.4], [Vector2(6, 10), 2.4]]:
		_ci.draw_circle(h[0], h[1], _c(Color("2a0e12")))
		_ci.draw_circle(h[0] + Vector2(0.6, -0.4), h[1] * 0.35, _c(Color("ffe45c")))
	# delikten uzanan zombi kolları
	for arm in [[Vector2(-14, -6), Vector2(-24, -14 + f * 2.0)], [Vector2(12, 4), Vector2(22, 10 - f * 2.0)], [Vector2(-4, 12), Vector2(-8, 22)]]:
		_ci.draw_line(arm[0], arm[1], _ol, 3.4 + _w, true)
		_ci.draw_line(arm[0], arm[1], _c(SKIN_DARK), 3.4, true)
		_ci.draw_circle(arm[1], 2.4, _c(SKIN))
	_blood_spots([Vector2(-10, 10), Vector2(10, -12), Vector2(0, 0)])
	# küçük gömülü kafa
	_head(Vector2(6, -20), 7.0, 0.2, true, Color("ffb020"))


## Sonsuz boss: Gölge İkiz — uzun, ince, pelerinli karanlık figür; mor yanan gözler, pençe kollar
func _draw_shade() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	var cloak := main_color
	# yırtık pelerin (aşağıda dalgalanan uçlar)
	var pts := PackedVector2Array([Vector2(-12, -14), Vector2(10, -15), Vector2(15, 6)])
	for i in 6:
		var x := 15.0 - i * 5.6
		pts.append(Vector2(x, 20.0 + (3.0 if (i + int(f > 0.0)) % 2 == 0 else -1.0)))
	pts.append(Vector2(-16, 8))
	_shape(pts, cloak)
	_ci.draw_line(Vector2(-2, -14), Vector2(-4, 16), _c(cloak.darkened(0.4)), 1.6)
	# kapüşon + boşlukta yanan gözler
	var hood := PackedVector2Array()
	for i in 11:
		var a := PI * 0.85 + PI * 1.3 * i / 10.0
		hood.append(Vector2(3, -21) + Vector2(cos(a) * 10.0, sin(a) * 10.5))
	_shape(hood, cloak.darkened(0.2))
	_ell(Vector2(5, -20), 6.0, 5.5, Color("0a0610"))
	_ci.draw_circle(Vector2(3, -21), 1.9, _c(Color("d060ff")))
	_ci.draw_circle(Vector2(8, -21), 1.9, _c(Color("d060ff")))
	# uzun pençe kollar
	_arm(Vector2(9, -8), Vector2(22, -1 - f * 3.0), 6.0)
	for k in 3:
		var tip := Vector2(29, -6 + k * 3.5 - f * 3.0)
		_ci.draw_line(Vector2(22, -1 - f * 3.0), tip, _ol, 2.0 + _w, true)
		_ci.draw_line(Vector2(22, -1 - f * 3.0), tip, _c(Color("e0d8f0")), 1.8, true)
	_arm(Vector2(-9, -8), Vector2(-18, 3 + f * 3.0), 6.0)


## Sonsuz boss: Çürümüş Tank — paslı zırhlı araç gövdesine kaynaşmış dev zombi; namlu, paletler
func _draw_rottank() -> void:
	var f := 1.0 if _frame == 0 else -1.0
	# paletler
	for y in [10.0]:
		_shape(PackedVector2Array([Vector2(-24, y), Vector2(22, y), Vector2(25, y + 9), Vector2(-26, y + 9)]), Color("2a2a2a"))
		for i in 9:
			var x := -22.0 + i * 5.5 + (1.5 if f > 0.0 else -1.0)
			_ci.draw_circle(Vector2(x, y + 4.5), 2.0, _c(Color("5a5a52")))
	# paslı zırh gövde
	_shape(PackedVector2Array([Vector2(-22, -4), Vector2(-16, -12), Vector2(16, -12), Vector2(22, -4), Vector2(22, 11), Vector2(-22, 11)]), main_color)
	for x in [-14.0, -2.0, 10.0]:
		_ci.draw_circle(Vector2(x, 0), 1.6, _c(main_color.darkened(0.5)))   # perçin
	_ci.draw_rect(Rect2(-18, 4, 10, 4), _c(Color("8a4a22")))   # pas lekesi
	_ci.draw_rect(Rect2(6, -6, 8, 3), _c(Color("8a4a22")))
	# kule: içinden çıkan zombi gövdesi
	_ell(Vector2(-2, -15), 11.0, 7.0, main_color.darkened(0.15))
	_torso(Rect2(-7, -28, 12, 13), Color("4a5a3a"), true)
	_head(Vector2(-1, -31), 6.5, -0.1, true, Color("ff6a2a"))
	# namlu
	_ci.draw_line(Vector2(6, -16), Vector2(32, -18 - f), _ol, 6.0 + _w, true)
	_ci.draw_line(Vector2(6, -16), Vector2(32, -18 - f), _c(Color("4a4f48")), 6.0, true)
	_ci.draw_circle(Vector2(32, -18 - f), 3.4, _c(Color("1a1a1a")))
	_blood_spots([Vector2(-10, -2), Vector2(14, 6)])
	# zincirle bağlı kol
	_arm(Vector2(-6, -24), Vector2(-16, -10 + f * 2.0), 5.5)


func _legs(f: float, col: Color, scale_w: float) -> void:
	var w := 5.0 * scale_w
	_ell(Vector2(-5 - f * 2.0, 13), w, 7.0, col.darkened(0.12))   # arka bacak gölgede
	_ell(Vector2(5 + f * 2.0, 13), w, 7.0, col)
	# Dizde yırtık: deri görünür
	_ci.draw_colored_polygon(PackedVector2Array([Vector2(3 + f * 2.0, 12), Vector2(7 + f * 2.0, 11.5), Vector2(6 + f * 2.0, 14.5), Vector2(4 + f * 2.0, 14)]), _c(SKIN_DARK))
	_ell(Vector2(-4 - f * 2.0, 18.5), w + 1.0, 2.8, Color("2a2420"))
	_ell(Vector2(6 + f * 2.0, 18.5), w + 1.0, 2.8, Color("2a2420"))


func _torso(r: Rect2, col: Color, torn: bool) -> void:
	_torso_shape(r, col, torn)
	if col != SKIN_DARK:   # çıplak gövdede kıyafet detayı yok
		_torso_details(r, col, torn)


## Kıyafet detayı: yaka, sırt tarafı gölgesi, yırtık delik (altından deri görünür), dikiş
func _torso_details(r: Rect2, col: Color, torn: bool) -> void:
	var dark := _c(col.darkened(0.38))
	# Sırt tarafı gölgesi (ışık önden-üstten)
	_ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(1.5, 5), r.position + Vector2(4.5, 5),
		Vector2(r.position.x + 4.5, r.end.y - 4), Vector2(r.position.x + 1.5, r.end.y - 2)]), Color(0, 0, 0, 0.16))
	# V yaka
	var cx := r.position.x + r.size.x * 0.62
	_ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 3.5, r.position.y + 0.5), Vector2(cx + 3.5, r.position.y + 0.5),
		Vector2(cx, r.position.y + 5.5)]), _c(SKIN_DARK))
	_ci.draw_polyline(PackedVector2Array([Vector2(cx - 4.5, r.position.y + 0.5), Vector2(cx, r.position.y + 6.5),
		Vector2(cx + 4.5, r.position.y + 0.5)]), dark, 1.4, true)
	if torn:
		# Yırtık: deri görünen düzensiz delik + iplik
		var h := r.position + Vector2(r.size.x * 0.28, r.size.y * 0.42)
		var hole := PackedVector2Array([h, h + Vector2(3.5, -1.5), h + Vector2(5, 1.5), h + Vector2(2.5, 2.5), h + Vector2(0.5, 4.5), h + Vector2(-1, 1.5)])
		_ci.draw_colored_polygon(hole, _c(SKIN_DARK))
		var closed := hole.duplicate()
		closed.append(hole[0])
		_ci.draw_polyline(closed, dark, 1.1, true)
		_ci.draw_line(h + Vector2(5, 1.5), h + Vector2(7, 3.5), dark, 0.9)
	else:
		# Dikiş çizgisi
		_ci.draw_line(Vector2(cx, r.position.y + 6.5), Vector2(cx - 0.5, r.end.y - 2), dark, 1.0)


func _torso_shape(r: Rect2, col: Color, torn: bool) -> void:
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
	_ci.draw_line(shoulder, hand, _ol, thick + _w * 2.0, true)
	_ci.draw_line(shoulder, hand, _c(SKIN_DARK), thick, true)
	# Silindir gölgelendirme: üst yarı açık, alt kenar koyu
	var d := hand - shoulder
	var nrm := Vector2(-d.y, d.x).normalized()
	if nrm.y > 0.0:
		nrm = -nrm
	_ci.draw_line(shoulder + nrm * thick * 0.18, hand + nrm * thick * 0.18, _c(SKIN), thick * 0.62, true)
	_ci.draw_line(shoulder + nrm * thick * 0.32, hand + nrm * thick * 0.32, _c(SKIN.lightened(0.25)), maxf(thick * 0.16, 0.8), true)
	_ci.draw_circle(hand, thick * 0.5 + _w * 0.6, _ol)
	_ci.draw_circle(hand, thick * 0.5, _c(SKIN))
	_ci.draw_circle(hand + Vector2(-thick * 0.12, -thick * 0.15), thick * 0.2, _c(SKIN.lightened(0.22)))


func _head(c: Vector2, r: float, tilt: float, open_mouth: bool = false, eye_col: Color = EYE_GLOW) -> void:
	_ci.draw_colored_polygon(DrawUtil.ellipse_points(c + Vector2(-r * 0.1, r * 0.95), r * 0.7, r * 0.25, 10), Color(0, 0, 0, 0.22))   # boyun gölgesi
	_circ(c, r, SKIN)
	# Göz çukurları ve elmacık kemiği gölgesi (çökük yüz)
	_ci.draw_colored_polygon(DrawUtil.ellipse_points(c + Vector2(r * 0.5, -r * 0.1 + tilt * 4.0), r * 0.55, r * 0.3, 10), Color(SKIN_DARK.darkened(0.25), 0.55))
	_ci.draw_arc(c + Vector2(r * 0.55, r * 0.25), r * 0.4, 0.3, 1.6, 5, Color(SKIN_DARK.darkened(0.3), 0.6), maxf(r * 0.08, 0.8))
	# Kafada yara/dikiş
	_ci.draw_line(c + Vector2(-r * 0.55, r * 0.05), c + Vector2(-r * 0.2, r * 0.4), _c(BLOOD), maxf(r * 0.1, 1.0))
	_shape(PackedVector2Array([c + Vector2(-r * 0.9, -r * 0.35), c + Vector2(-r * 0.4, -r * 1.05),
		c + Vector2(r * 0.2, -r * 0.8), c + Vector2(-r * 0.2, -r * 0.45)]), Color("3d3a33"), false)   # seyrek saç
	var e1 := c + Vector2(r * 0.25, -r * 0.15 + tilt * 4.0)
	var e2 := c + Vector2(r * 0.75, -r * 0.05 + tilt * 4.0)
	_ci.draw_circle(e1, r * 0.3, _c(MOUTH))
	_ci.draw_circle(e2, r * 0.24, _c(MOUTH))
	_ci.draw_circle(e1 + Vector2(0.6, 0), r * 0.12, eye_col)
	_ci.draw_circle(e2 + Vector2(0.4, 0.3), r * 0.09, eye_col)
	var my := c.y + r * 0.45
	if open_mouth:
		_ci.draw_circle(Vector2(c.x + r * 0.6, my), r * 0.3, _c(MOUTH))
	else:
		_ci.draw_colored_polygon(PackedVector2Array([Vector2(c.x + r * 0.15, my - 1), Vector2(c.x + r * 0.95, my - 2),
			Vector2(c.x + r * 0.85, my + 2), Vector2(c.x + r * 0.25, my + 2.5)]), _c(MOUTH))
		_ci.draw_rect(Rect2(c.x + r * 0.4, my - 1.5, 1.6, 1.8), Color("e8e0c8"))
		_ci.draw_rect(Rect2(c.x + r * 0.65, my - 1.8, 1.6, 1.8), Color("e8e0c8"))


func _blood_spots(points: Array) -> void:
	for p: Vector2 in points:
		_ci.draw_circle(p, 2.4, _c(BLOOD))
		_ci.draw_circle(p + Vector2(1.6, 2.2), 1.3, _c(BLOOD))


func _shape(pts: PackedVector2Array, col: Color, outlined: bool = true) -> void:
	var c := _c(col)
	DrawUtil.fill(_ci, pts, c)   # üstten ışık: dikey gradyan
	if outlined and c.a > 0.5:
		DrawUtil._rim_light(_ci, pts, c)
	if outlined:
		var closed := pts.duplicate()
		closed.append(pts[0])
		_ci.draw_polyline(closed, _ol, _w, true)


func _ell(center: Vector2, rx: float, ry: float, col: Color) -> void:
	_shape(DrawUtil.ellipse_points(center, rx, ry, 18), col)
	if minf(rx, ry) >= 7.0 and col.a > 0.5:
		DrawUtil._specular(_ci, center, rx, ry)


func _circ(center: Vector2, r: float, col: Color) -> void:
	_ci.draw_circle(center, r + _w * 0.5, _ol)
	var inner := maxf(r - _w * 0.5, 0.5)
	if inner < 3.0:
		_ci.draw_circle(center, inner, _c(col))
		return
	DrawUtil.fill(_ci, DrawUtil.ellipse_points(center, inner, inner, 18), _c(col))
	if inner >= 5.5 and col.a > 0.5:
		DrawUtil._specular(_ci, center, inner, inner)
