class_name SanctuaryUltimate
extends UltimateAbility
## Sahra Doktoru — ŞİFA ALANI: anında %30 can; alan içinde zombiler yavaşlar, oyuncu iyileşir.

@export var radius: float = 230.0
@export var heal_pct: float = 0.3


func activate(p: Player, s: Dictionary) -> void:
	s["at"] = p.global_position
	s["acc"] = 0.0
	p.heal(p.max_hp * heal_pct)


func tick(p: Player, s: Dictionary, delta: float) -> bool:
	var at: Vector2 = s["at"]
	for e in Combat.enemies_in_circle(at, radius):
		e.add_slow(0.6, 0.3)
	s["acc"] = float(s["acc"]) + delta
	if s["acc"] >= 0.6:
		s["acc"] = 0.0
		if p.global_position.distance_to(at) < radius:
			p.heal(1.0)
	return super.tick(p, s, delta)


func draw(ci: CanvasItem, _p: Player, s: Dictionary) -> void:
	var at: Vector2 = s.get("at", Vector2.ZERO)
	var t := float(s.get("t", 0.0))
	ci.draw_circle(at, radius, Color(0.3, 0.95, 0.5, 0.10))
	ci.draw_arc(at, radius, 0.0, TAU, 48, Color(0.4, 1.0, 0.55, 0.6), 4.0, true)
	ci.draw_rect(Rect2(at + Vector2(-8, -26 - 4.0 * sin(t * 4.0)), Vector2(16, 52)), Color(0.4, 1.0, 0.55, 0.35))
	ci.draw_rect(Rect2(at + Vector2(-26, -8 - 4.0 * sin(t * 4.0)), Vector2(52, 16)), Color(0.4, 1.0, 0.55, 0.35))
