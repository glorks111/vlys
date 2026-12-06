class_name ToxicCloudUltimate
extends UltimateAbility
## Kimyager — ZEHİR BULUTU: oyuncuyu takip eden zehirli bulut; içindeki zombiler zehirlenir ve yavaşlar.

@export var radius: float = 220.0


func activate(_p: Player, s: Dictionary) -> void:
	s["acc"] = 0.0


func tick(p: Player, s: Dictionary, delta: float) -> bool:
	s["acc"] = float(s["acc"]) + delta
	if s["acc"] >= 0.5:
		s["acc"] = 0.0
		var dps := power(p, 6.0, 0.4, 0.8)
		for e in Combat.enemies_in_circle(p.global_position, radius):
			e.add_poison(dps, 3.0)
			e.add_slow(0.35, 0.6)
	return super.tick(p, s, delta)


func draw(ci: CanvasItem, p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var c := p.global_position
	ci.draw_circle(c, radius, Color(0.45, 0.9, 0.2, 0.12))
	for i in 7:
		var a := t * 0.8 + TAU * i / 7.0
		ci.draw_circle(c + Vector2.from_angle(a) * radius * 0.6, 40.0 + 8.0 * sin(t * 3.0 + i), Color(0.5, 0.95, 0.25, 0.16))
