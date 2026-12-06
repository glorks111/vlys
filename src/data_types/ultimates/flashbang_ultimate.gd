class_name FlashbangUltimate
extends UltimateAbility
## Polis — ŞOK BOMBASI: geniş alandaki zombileri sersemletir (neredeyse durur) ve hasar verir.

@export var radius: float = 380.0


func activate(p: Player, s: Dictionary) -> void:
	s["at"] = p.global_position
	var dmg := power(p, 14.0, 0.8, 1.0)
	for e in Combat.enemies_in_circle(p.global_position, radius):
		hit(e, dmg, p.global_position, 10.0)
		if e.is_alive:
			e.add_slow(0.9, duration)
	RingFx.spawn(p.global_position, radius, Color("e8f0ff"))
	p.grant_invulnerability(0.6)


func draw(ci: CanvasItem, _p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var k := clampf(1.0 - t / 0.6, 0.0, 1.0)
	if k > 0.0:
		ci.draw_circle(s.get("at", Vector2.ZERO), radius, Color(1, 1, 1, 0.35 * k))
