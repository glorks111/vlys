class_name MinigunUltimate
extends UltimateAbility
## Eski Asker — AĞIR ATEŞ: birkaç saniye tüm silahlar 3 kat hızlı ateş eder.

@export var fire_rate: float = 3.0


func activate(p: Player, _s: Dictionary) -> void:
	p.fire_rate_mult = fire_rate


func end(p: Player, _s: Dictionary) -> void:
	p.fire_rate_mult = 1.0


func draw(ci: CanvasItem, p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var r := 48.0 + 6.0 * sin(t * 30.0)
	ci.draw_arc(p.global_position, r, 0.0, TAU, 32, Color(1.0, 0.8, 0.25, 0.7), 4.0, true)
	ci.draw_arc(p.global_position, r + 10.0, t * 6.0, t * 6.0 + PI, 20, Color(1.0, 0.55, 0.15, 0.5), 3.0, true)
