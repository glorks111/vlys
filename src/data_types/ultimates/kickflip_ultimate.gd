class_name KickflipUltimate
extends UltimateAbility
## Kaykaycı — KICKFLIP: havaya sıçrar (dokunulmaz), inerken şok dalgası; kısa süre çok hızlı.

@export var radius: float = 200.0


func activate(p: Player, s: Dictionary) -> void:
	s["landed"] = false
	p.grant_invulnerability(duration)
	p.speed_mult = 1.6


func tick(p: Player, s: Dictionary, delta: float) -> bool:
	var t := float(s.get("t", 0.0))
	p.visual.position.y = -sin(clampf(t / 0.8, 0.0, 1.0) * PI) * 40.0
	if t >= 0.8 and not s["landed"]:
		s["landed"] = true
		p.visual.position.y = 0.0
		var dmg := power(p, 18.0, 1.0, 1.0)
		for e in Combat.enemies_in_circle(p.global_position, radius):
			hit(e, dmg, p.global_position, 16.0)
		RingFx.spawn(p.global_position, radius, Color("6ad0ff"))
		Events.screen_shake_requested.emit(0.3, 0.15)
	return super.tick(p, s, delta)


func end(p: Player, _s: Dictionary) -> void:
	p.speed_mult = 1.0
	p.visual.position.y = 0.0
