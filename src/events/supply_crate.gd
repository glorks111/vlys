class_name SupplyCrate
extends Node2D
## İkmal sandığı: paraşütle süzülerek iner, oyuncu yanında 0,8 sn durunca açılır.
## Ödül: malzeme + can + (şansa bağlı) eşya.

const OPEN_RADIUS := 70.0
const FALL_TIME := 2.6
const OPEN_TIME := 0.8

var reward_scale: float = 1.0
var auto_open: bool = false
var _fall: float = FALL_TIME
var _open_t: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	z_index = 3


func landed() -> bool:
	return _fall <= 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _fall > 0.0:
		_fall -= delta
		return
	var p := Game.get_player()
	if p == null:
		return
	if auto_open or p.global_position.distance_to(global_position) < OPEN_RADIUS:
		_open_t += delta
		if _open_t >= OPEN_TIME or auto_open:
			_open(p)
	else:
		_open_t = maxf(_open_t - delta, 0.0)


func _open(p: Player) -> void:
	var mats := int((10 + RunState.wave * 3) * reward_scale)
	MaterialPickup.drop(global_position, mats, Enemy.MATERIAL_SCENE, Game.current.pickups_root)
	p.heal(p.max_hp * 0.25)
	var msg := tr("EVT_SUPPLY_OPENED")
	if randf() < 0.35 * reward_scale:
		var it := RunEvents.give_random_item(GameConst.Rarity.RARE)
		if it:
			msg += "\n+" + tr(it.name_key)
	Fx.text(global_position + Vector2(0, -70), msg, Color("7ad07a"), true)
	Fx.explosion(global_position, 40.0)
	print("[Vlys] İkmal açıldı")
	queue_free()


func _draw() -> void:
	var h := maxf(_fall, 0.0) / FALL_TIME * 520.0
	var sway := sin(_t * 2.2) * 14.0 * (h / 520.0)
	# gölge (inerken büyür)
	var sk := 1.0 - h / 520.0 * 0.6
	DrawUtil.soft_shadow(self, Vector2(0, 8), 30.0 * sk, 11.0 * sk, 1.4)
	var c := Vector2(sway, -h - 20)
	if h > 0.0:   # paraşüt
		var top := c + Vector2(0, -90)
		DrawUtil.shape(self, PackedVector2Array([top + Vector2(-60, 20), top + Vector2(-40, -12), top + Vector2(0, -22),
			top + Vector2(40, -12), top + Vector2(60, 20)]), Color("d8d0b8"), 2.5)
		for x in [-40.0, 0.0, 40.0]:
			draw_line(top + Vector2(x * 0.9, 10), top + Vector2(x * 0.9, -14), Color("b8402e"), 6.0)
		for x in [-58.0, -20.0, 20.0, 58.0]:
			draw_line(top + Vector2(x, 20), c + Vector2(x * 0.3, -18), Color(0.85, 0.85, 0.8, 0.8), 1.5)
	_draw_crate(c)
	if h <= 0.0:
		var k := 0.5 + 0.5 * sin(_t * 5.0)
		draw_arc(Vector2(0, -20), OPEN_RADIUS, 0.0, TAU, 40, Color(0.5, 1.0, 0.5, 0.25 + 0.2 * k), 3.0, true)
		if _open_t > 0.0:
			draw_arc(Vector2(0, -20), 40.0, -PI / 2.0, -PI / 2.0 + TAU * (_open_t / OPEN_TIME), 32, Color("7ad07a"), 6.0, true)


## Ahşap ikmal sandığı: tahta dokusu, metal köşe bantları, şablon kızıl haç
func _draw_crate(c: Vector2) -> void:
	var r := Rect2(c + Vector2(-25, -23), Vector2(50, 42))
	DrawUtil.rounded_rect(self, r, 3.0, Color("6b7a3a"), 3.0)
	# Tahtalar ve damar çizgileri
	for k in range(1, 4):
		var y := r.position.y + r.size.y * k / 4.0
		draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y), Color("3e4720"), 1.6)
	var grain := RandomNumberGenerator.new()
	grain.seed = 77
	for k in 6:
		var y := r.position.y + grain.randf_range(4, r.size.y - 4)
		var x := r.position.x + grain.randf_range(4, r.size.x - 18)
		draw_line(Vector2(x, y), Vector2(x + grain.randf_range(8, 14), y + 0.5), Color(0.25, 0.3, 0.12, 0.55), 1.0)
	# Çapraz destek tahtası
	draw_line(r.position + Vector2(5, 5), r.end - Vector2(5, 5), Color("4a5428"), 5.0)
	draw_line(r.position + Vector2(5, 4), r.end - Vector2(5, 6), Color(1, 1, 1, 0.12), 1.2)
	# Metal köşe bantları + perçinler
	for corner in [r.position, Vector2(r.end.x - 9, r.position.y), Vector2(r.position.x, r.end.y - 9), r.end - Vector2(9, 9)]:
		draw_rect(Rect2(corner, Vector2(9, 9)), Color("8a8e94"))
		draw_rect(Rect2(corner, Vector2(9, 2)), Color("c8ccd2"))
		draw_circle(corner + Vector2(4.5, 5.0), 1.3, Color("4a4c50"))
	# Kızıl haç (beyaz zemin üstünde)
	DrawUtil.rounded_rect(self, Rect2(c + Vector2(-9, -12), Vector2(18, 18)), 3.0, Color("ece6cc"), 2.0)
	draw_rect(Rect2(c + Vector2(-2.5, -9), Vector2(5, 12)), Color("c0392b"))
	draw_rect(Rect2(c + Vector2(-6, -5.5), Vector2(12, 5)), Color("c0392b"))
	draw_rect(Rect2(r.position, r.size), Color("2a2216"), false, 2.0)
