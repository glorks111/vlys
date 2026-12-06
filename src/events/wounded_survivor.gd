class_name WoundedSurvivor
extends Node2D
## Yaralı hayatta kalan: 20 sn hayatta tutulursa ödül verir. Yakındaki zombiler ona saldırır
## (Enemy.lure). Oyuncu yanındayken yavaşça iyileşir.

const PROTECT_TIME := 20.0

var max_hp: float = 60.0
var hp: float = 60.0
var _t: float = 0.0
var _done: bool = false


func _ready() -> void:
	z_index = 3
	max_hp = 50.0 + RunState.wave * 6.0
	hp = max_hp
	Enemy.lure = self


func _exit_tree() -> void:
	if Enemy.lure == self:
		Enemy.lure = null


func take_damage(amount: float) -> void:
	if _done:
		return
	hp -= amount
	if hp <= 0.0:
		_done = true
		Fx.text(global_position + Vector2(0, -70), tr("EVT_SURVIVOR_DIED"), Color("ff6a6a"), true)
		print("[Vlys] Yaralı hayatta kalan öldü")
		queue_free()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var p := Game.get_player()
	if p and p.global_position.distance_to(global_position) < 150.0:
		hp = minf(hp + max_hp * 0.04 * delta, max_hp)
	queue_redraw()
	if _t >= PROTECT_TIME:
		_done = true
		var it := RunEvents.give_random_item(GameConst.Rarity.RARE)
		MaterialPickup.drop(global_position, 8 + RunState.wave * 2, Enemy.MATERIAL_SCENE, Game.current.pickups_root)
		var msg := tr("EVT_SURVIVOR_SAVED")
		if it:
			msg += "\n+" + tr(it.name_key)
		Fx.text(global_position + Vector2(0, -80), msg, Color("7ad07a"), true)
		print("[Vlys] Hayatta kalan kurtarıldı")
		queue_free()


func _draw() -> void:
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	# yerde oturan yaralı: gövde, kafa, sargı
	draw_circle(Vector2(0, -22), 18.0, Color("1a1418"))
	draw_circle(Vector2(0, -22), 15.0, Color("5a7a9a"))
	draw_circle(Vector2(0, -46), 12.0, Color("1a1418"))
	draw_circle(Vector2(0, -46), 9.5, Color("e0b090"))
	draw_rect(Rect2(-10, -52, 20, 5), Color("f0f0f0"))
	draw_circle(Vector2(5, -18), 4.0, Color("b02020"))
	# yardım işareti ve can barı
	var k := 0.5 + 0.5 * sin(_t * 6.0)
	draw_circle(Vector2(0, -84), 13.0, Color(1, 1, 1, 0.8))
	draw_rect(Rect2(-3, -93, 6, 18), Color(0.85, 0.15, 0.15, 0.7 + 0.3 * k))
	draw_rect(Rect2(-9, -87, 18, 6), Color(0.85, 0.15, 0.15, 0.7 + 0.3 * k))
	draw_rect(Rect2(-30, -68, 60, 7), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-30, -68, 60 * clampf(hp / max_hp, 0.0, 1.0), 7), Color("5ad06a"))
	# koruma süresi halkası
	draw_arc(Vector2(0, -22), 60.0, -PI / 2.0, -PI / 2.0 + TAU * (_t / PROTECT_TIME), 40, Color(0.5, 0.9, 1.0, 0.7), 4.0, true)
