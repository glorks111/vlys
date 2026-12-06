class_name RescueFlare
extends Node2D
## İşaret fişeği: yerdeki fişeği al -> ateşlenir; 15 sn işaret alanında kal (dışarıdayken sayaç durur).
## Zombiler kırmızı ışığa çekilir. Süre dolunca kurtarma helikopteri ikmal bırakır.

const PICK_RADIUS := 60.0
const ZONE_RADIUS := 240.0
const HOLD_TIME := 15.0

var fired: bool = false
var auto: bool = false
var _hold: float = 0.0
var _t: float = 0.0
var _done: bool = false


func _ready() -> void:
	z_index = 2


func _exit_tree() -> void:
	if Enemy.lure == self:
		Enemy.lure = null


func take_damage(_amount: float) -> void:
	pass


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var p := Game.get_player()
	if p == null or _done:
		return
	var d := p.global_position.distance_to(global_position)
	if not fired:
		if d < PICK_RADIUS or auto:
			fired = true
			Enemy.lure = self
			Fx.text(global_position + Vector2(0, -90), tr("EVT_FLARE_FIRED"), Color("ff5a4a"), true)
			print("[Vlys] İşaret fişeği ateşlendi")
		return
	if d < ZONE_RADIUS or auto:
		_hold += delta
	if _hold >= HOLD_TIME:
		_done = true
		Enemy.lure = null
		_rescue()


func _rescue() -> void:
	print("[Vlys] Kurtarma helikopteri geldi")
	Fx.text(global_position + Vector2(0, -110), tr("EVT_HELI"), Color("7ad07a"), true)
	MaterialPickup.drop(global_position, 25 + RunState.wave * 4, Enemy.MATERIAL_SCENE, Game.current.pickups_root)
	for k in 2:
		var c := SupplyCrate.new()
		c.reward_scale = 1.3
		c.auto_open = auto
		get_parent().add_child(c)
		c.global_position = Game.get_arena().clamp_inside(global_position + Vector2.from_angle(PI * k + 0.4) * 110.0, 60.0)
	queue_free()


func _draw() -> void:
	if not fired:
		var k := 0.5 + 0.5 * sin(_t * 6.0)
		draw_circle(Vector2.ZERO, 30.0 + k * 6.0, Color(1, 0.3, 0.2, 0.18))
		draw_rect(Rect2(-6, -26, 12, 26), Color("1a1010"))
		draw_rect(Rect2(-4, -24, 8, 22), Color("e04030"))
		draw_rect(Rect2(-4, -30, 8, 6), Color("f0d040"))
		draw_arc(Vector2.ZERO, PICK_RADIUS, 0.0, TAU, 32, Color(1, 0.4, 0.3, 0.5), 2.5, true)
		return
	var flick := 0.8 + 0.2 * sin(_t * 23.0)
	draw_circle(Vector2.ZERO, ZONE_RADIUS, Color(1, 0.2, 0.15, 0.08 * flick))
	draw_arc(Vector2.ZERO, ZONE_RADIUS, 0.0, TAU, 64, Color(1, 0.3, 0.2, 0.6), 4.0, true)
	draw_arc(Vector2.ZERO, ZONE_RADIUS - 12.0, -PI / 2.0, -PI / 2.0 + TAU * (_hold / HOLD_TIME), 64, Color("ffd23a"), 8.0, true)
	draw_circle(Vector2.ZERO, 14.0 * flick, Color(1, 0.5, 0.3))
	draw_circle(Vector2.ZERO, 7.0, Color(1, 1, 0.8))
	# yükselen duman
	for i in 6:
		var y := -fmod(_t * 60.0 + i * 40.0, 240.0)
		draw_circle(Vector2(sin(_t + i) * 10.0, y - 20.0), 10.0 + -y * 0.08, Color(0.9, 0.3, 0.25, 0.25 * (1.0 + y / 240.0)))
