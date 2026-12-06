class_name GhostUltimate
extends UltimateAbility
## Kurye — HAYALET KOŞU: dokunulmaz ve çok hızlı; içinden geçtiği zombilere hasar verir.

@export var contact_radius: float = 70.0


func activate(p: Player, s: Dictionary) -> void:
	s["acc"] = 0.0
	p.speed_mult = 1.55
	p.visual.modulate = Color(0.7, 0.9, 1.0, 0.55)


func tick(p: Player, s: Dictionary, delta: float) -> bool:
	p.grant_invulnerability(0.1)
	s["acc"] = float(s["acc"]) + delta
	if s["acc"] >= 0.25:
		s["acc"] = 0.0
		var dmg := power(p, 8.0, 0.8, 0.8)
		for e in Combat.enemies_in_circle(p.global_position, contact_radius):
			hit(e, dmg, p.global_position, 10.0)
	return super.tick(p, s, delta)


func end(p: Player, _s: Dictionary) -> void:
	p.speed_mult = 1.0
	p.visual.modulate = Color.WHITE


func draw(ci: CanvasItem, p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	ci.draw_circle(p.global_position, contact_radius, Color(0.5, 0.8, 1.0, 0.12 + 0.05 * sin(t * 20.0)))
