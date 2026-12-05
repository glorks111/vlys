class_name RunnerRushMod
extends DangerModifier
## Kademe 1: koşan zombiler daha hızlı; her N. dalgada tek noktadan sürü gelir.

@export var runner_id: StringName = &"runner"
@export var speed_multiplier: float = 1.2
@export var horde_every: int = 4
@export var horde_min: int = 8
@export var horde_max: int = 12


func enemy_spawned(enemy: Enemy) -> void:
	if enemy.data.id == runner_id:
		enemy.speed *= speed_multiplier


func wave_start(wm: WaveManager, wave: int) -> void:
	if horde_every > 0 and wave % horde_every == 0:
		var data := wm.find_enemy(runner_id)
		if data:
			wm.schedule_group(data, RunState.rng.randi_range(horde_min, horde_max), 0.5, "Sürü")
