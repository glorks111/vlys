class_name Hazard
extends Node2D
## Tehlike kademesi zemin tehlikelerinin ortak tabanı. Dalga bitince Game hepsini temizler.

const GROUP := &"hazard"


static func add(h: Hazard, at: Vector2, on_floor: bool = true) -> void:
	if Game.current == null:
		h.free()
		return
	(Game.current.pickups_root if on_floor else Game.current.effects_root).add_child(h)
	h.global_position = at
	h.add_to_group(GROUP)


static func clear_all(tree: SceneTree) -> void:
	for h in tree.get_nodes_in_group(GROUP):
		h.queue_free()


static func wave_damage(base: float) -> float:
	if Game.current == null:
		return base
	return base * RunState.get_config().damage_multiplier(RunState.wave, RunState.danger)
