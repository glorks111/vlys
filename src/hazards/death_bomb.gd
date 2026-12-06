class_name DeathBomb
extends Hazard
## Kademe 3: ölen zombinin yerinde gecikmeli patlama. Uyarı halkası dolar, sonra oyuncuya hasar verir.

var radius: float = 120.0
var damage: float = 5.0
var delay: float = 0.8
var _t: float = 0.0


static func spawn(at: Vector2, p_radius: float, p_damage: float, p_delay: float) -> void:
	var b := DeathBomb.new()
	b.radius = p_radius
	b.damage = Hazard.wave_damage(p_damage)
	b.delay = p_delay
	Hazard.add(b, at)


func _process(delta: float) -> void:
	_t += delta
	if _t >= delay:
		var player := Game.get_player()
		if player and not player.is_dead and global_position.distance_to(player.global_position) < radius + player.hit_radius:
			player.damage_tag = "patlama"
			player.take_damage(damage)
		Fx.explosion(global_position, radius)
		Events.screen_shake_requested.emit(0.25 if radius > 100.0 else 0.12, 0.2)
		DangerLog.once("bomb", "[Vlys] Ölüm patlaması")
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / delay, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(_t * 30.0)
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.3, 0.15, 0.08 + 0.08 * k))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.35, 0.2, 0.7), 3.0, true)
	draw_circle(Vector2.ZERO, radius * k, Color(1.0, 0.45, 0.15, 0.18 + 0.12 * blink))
	draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.9 * blink, 0.3, 0.9))
