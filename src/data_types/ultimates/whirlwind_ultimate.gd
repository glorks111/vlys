class_name WhirlwindUltimate
extends UltimateAbility
## Kasap — KASIRGA: dönerek çevresindeki her şeyi biçer (0,2 sn'de bir alan hasarı + kanama).

@export var radius: float = 170.0
@export var tick_interval: float = 0.2


func activate(p: Player, s: Dictionary) -> void:
	s["acc"] = 0.0
	p.speed_mult = 1.15


func tick(p: Player, s: Dictionary, delta: float) -> bool:
	s["acc"] = float(s["acc"]) + delta
	while s["acc"] >= tick_interval:
		s["acc"] = float(s["acc"]) - tick_interval
		var dmg := power(p, 6.0, 1.2, 0.0)
		for e in Combat.enemies_in_circle(p.global_position, radius):
			hit(e, dmg, p.global_position, 6.0)
			if e.is_alive:
				e.add_bleed(dmg * 0.3, 2.0)
	return super.tick(p, s, delta)


func end(p: Player, _s: Dictionary) -> void:
	p.speed_mult = 1.0


func draw(ci: CanvasItem, p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var c := p.global_position
	ci.draw_circle(c, radius, Color(0.8, 0.1, 0.1, 0.10))
	for i in 3:
		var a := t * 14.0 + TAU * i / 3.0
		ci.draw_arc(c, radius * 0.85, a, a + 1.2, 16, Color(0.9, 0.85, 0.8, 0.7), 6.0, true)
		ci.draw_arc(c, radius * 0.55, -a, -a + 0.9, 12, Color(0.75, 0.15, 0.15, 0.6), 5.0, true)
