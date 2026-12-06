class_name BloodRiteUltimate
extends UltimateAbility
## Tarikatçı — KAN AYİNİ: canının %15'ini feda eder; süre boyunca silahları 2 kat hasar verir ve
## her öldürme 1 can kazandırır.

func activate(p: Player, _s: Dictionary) -> void:
	p.hp = maxf(1.0, p.hp - p.max_hp * 0.15)
	Events.player_health_changed.emit(p.hp, p.max_hp)
	p.damage_mult_bonus = 2.0
	p.kill_heal = 1.0


func end(p: Player, _s: Dictionary) -> void:
	p.damage_mult_bonus = 1.0
	p.kill_heal = 0.0


func draw(ci: CanvasItem, p: Player, s: Dictionary) -> void:
	var t := float(s.get("t", 0.0))
	var c := p.global_position + Vector2(0, -20)
	for i in 5:
		var a := t * 2.0 + TAU * i / 5.0
		ci.draw_circle(c + Vector2.from_angle(a) * 60.0, 6.0, Color(0.85, 0.1, 0.15, 0.8))
	ci.draw_arc(c, 60.0, 0.0, TAU, 40, Color(0.7, 0.05, 0.1, 0.5), 3.0, true)
