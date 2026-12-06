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
	draw_set_transform(Vector2(0, 8), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 30.0 * sk, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var c := Vector2(sway, -h - 20)
	if h > 0.0:   # paraşüt
		var top := c + Vector2(0, -90)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-60, 20), top + Vector2(-40, -12), top + Vector2(0, -22),
			top + Vector2(40, -12), top + Vector2(60, 20)]), Color("d8d0b8"))
		for x in [-40.0, 0.0, 40.0]:
			draw_line(top + Vector2(x * 0.9, 10), top + Vector2(x * 0.9, -14), Color("b8402e"), 6.0)
		for x in [-58.0, -20.0, 20.0, 58.0]:
			draw_line(top + Vector2(x, 20), c + Vector2(x * 0.3, -18), Color(0.85, 0.85, 0.8, 0.8), 1.5)
	draw_rect(Rect2(c + Vector2(-26, -24), Vector2(52, 44)), Color("2a2216"))
	draw_rect(Rect2(c + Vector2(-23, -21), Vector2(46, 38)), Color("6b7a3a"))
	draw_rect(Rect2(c + Vector2(-23, -6), Vector2(46, 6)), Color("4a5428"))
	draw_rect(Rect2(c + Vector2(-6, -16), Vector2(12, 28)), Color("e8e0c0"))
	draw_rect(Rect2(c + Vector2(-12, -10), Vector2(24, 12)), Color("e8e0c0"))
	if h <= 0.0:
		var k := 0.5 + 0.5 * sin(_t * 5.0)
		draw_arc(Vector2(0, -20), OPEN_RADIUS, 0.0, TAU, 40, Color(0.5, 1.0, 0.5, 0.25 + 0.2 * k), 3.0, true)
		if _open_t > 0.0:
			draw_arc(Vector2(0, -20), 40.0, -PI / 2.0, -PI / 2.0 + TAU * (_open_t / OPEN_TIME), 32, Color("7ad07a"), 6.0, true)
