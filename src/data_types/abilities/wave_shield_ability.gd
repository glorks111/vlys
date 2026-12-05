class_name WaveShieldAbility
extends CharacterAbility
## Sahra Doktoru: her dalga başında maks canın bir yüzdesi kadar kalkan.

@export_range(0.0, 1.0) var max_hp_ratio: float = 0.2


func on_wave_start(player: Player) -> void:
	player.set_shield(ceilf(player.max_hp * max_hp_ratio))
