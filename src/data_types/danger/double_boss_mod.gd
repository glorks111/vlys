class_name DoubleBossMod
extends DangerModifier
## Kademe 5: son dalgada iki dev gelir (boss sistemi gelince ikisi farklı boss olacak).

@export var hp_ratio: float = 0.75
@export var at_time_ratio: float = 0.7   ## dalga süresinin bu oranı kalmışken


func wave_start(wm: WaveManager, wave: int) -> void:
	if wave == RunState.get_config().final_boss_wave and not RunState.endless:
		var elite := wm.spawn_table.elite
		wm.schedule_group(elite, 1, at_time_ratio, "Çift boss", hp_ratio)
		wm.schedule_group(elite, 1, at_time_ratio, "", hp_ratio)
