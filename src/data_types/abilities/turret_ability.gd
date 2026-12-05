class_name TurretAbility
extends CharacterAbility
## Mühendis: belirli aralıklarla taret kurar. Dalga sonunda taretler kaldırılır.

@export var interval: float = 10.0
@export var max_count: int = 3
@export var base_damage: float = 6.0
@export var ranged_scaling: float = 0.8


func on_wave_start(player: Player) -> void:
	state(player)["t"] = interval * 0.6   # ilk taret dalgaya ~4 sn kala değil, 4. saniyede


func tick(player: Player, delta: float) -> void:
	var s := state(player)
	s["t"] = float(s.get("t", 0.0)) + delta
	if s["t"] < interval:
		return
	s["t"] = 0.0
	var list: Array = s.get("turrets", [])
	list = list.filter(func(t: Variant) -> bool: return is_instance_valid(t))
	if list.size() >= max_count:
		var oldest: Node = list.pop_front()
		oldest.queue_free()
	var t := Turret.new()
	t.player = player
	t.base_damage = base_damage
	t.ranged_scaling = ranged_scaling
	player.get_parent().add_child(t)
	t.global_position = Game.get_arena().clamp_inside(player.global_position + Vector2(randf_range(-40, 40), 30), 30.0)
	t.reset_physics_interpolation()
	list.append(t)
	s["turrets"] = list
	print("[Vlys] Taret kuruldu (%d)" % list.size())


func on_wave_end(player: Player) -> void:
	var s := state(player)
	for t in s.get("turrets", []):
		if is_instance_valid(t):
			t.queue_free()
	s["turrets"] = []
