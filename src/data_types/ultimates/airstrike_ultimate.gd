class_name AirstrikeUltimate
extends UltimateAbility
## Mühendis — HAVA SALDIRISI: zombi kalabalıklarına uyarılı bombalar yağar.

@export var strikes: int = 9
@export var radius: float = 115.0
@export var delay: float = 0.55


func activate(p: Player, s: Dictionary) -> void:
	s["marks"] = []
	s["spawned"] = 0
	s["next"] = 0.0
	duration = strikes * 0.18 + delay + 0.2
	Events.screen_shake_requested.emit(0.2, 0.2)


func tick(p: Player, s: Dictionary, delta: float) -> bool:
	s["next"] = float(s["next"]) - delta
	if int(s["spawned"]) < strikes and s["next"] <= 0.0:
		s["next"] = 0.18
		s["spawned"] = int(s["spawned"]) + 1
		s["marks"].append({"at": _target(p), "t": delay})
	var marks: Array = s["marks"]
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		m["t"] = float(m["t"]) - delta
		if m["t"] <= 0.0:
			Combat.explode(m["at"], radius, power(p, 18.0, 0.0, 2.0), 0.1, 1.5, 8.0, 0.0, [], &"ultimate")
			marks.remove_at(i)
	return super.tick(p, s, delta) or not marks.is_empty()


func _target(p: Player) -> Vector2:
	var list := Combat.enemies_in_circle(p.global_position, 650.0)
	if list.is_empty():
		return p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(120.0, 400.0)
	return list[randi() % list.size()].global_position


func draw(ci: CanvasItem, _p: Player, s: Dictionary) -> void:
	for m in s.get("marks", []):
		BossBrain.draw_warning(ci, m["at"], radius, 1.0 - clampf(float(m["t"]) / delay, 0.0, 1.0), Color(1.0, 0.65, 0.2))
