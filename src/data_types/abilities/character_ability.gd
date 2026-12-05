class_name CharacterAbility
extends Resource
## Karakter yeteneği. CharacterData.abilities listesine eklenir; oyuncu olayları buraya iletir.
## Resource paylaşıldığı için çalışma durumu (sayaç vb.) player.ability_state[self] içinde tutulur.


func on_run_start(_player: Player) -> void:
	pass


func on_wave_start(_player: Player) -> void:
	pass


func on_wave_end(_player: Player) -> void:
	pass


func tick(_player: Player, _delta: float) -> void:
	pass


func on_enemy_killed(_player: Player, _enemy: Enemy) -> void:
	pass


## Yardımcı: yeteneğe ait durum sözlüğü
func state(player: Player) -> Dictionary:
	if not player.ability_state.has(self):
		player.ability_state[self] = {}
	return player.ability_state[self]
