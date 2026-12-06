class_name HarvestUltimate
extends UltimateAbility
## Çiftçi — HASAT ZAMANI: dev tırpan savuruşu; yerdeki tüm malzemeler toplanır.

@export var radius: float = 270.0


func activate(p: Player, s: Dictionary) -> void:
	s["at"] = p.global_position
	var dmg := power(p, 22.0, 1.5, 0.5)
	for e in Combat.enemies_in_circle(p.global_position, radius):
		hit(e, dmg, p.global_position, 14.0)
	MaterialPickup.collect_all_to(p)
	RingFx.spawn(p.global_position, radius, Color("e8c84a"))
	Events.screen_shake_requested.emit(0.3, 0.2)


func draw(ci: CanvasItem, _p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var k := clampf(t / 0.5, 0.0, 1.0)
	if k < 1.0:
		var c: Vector2 = s.get("at", Vector2.ZERO)
		ci.draw_arc(c, radius * 0.9, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color(0.95, 0.85, 0.4, 0.8 * (1.0 - k)), 14.0, true)
