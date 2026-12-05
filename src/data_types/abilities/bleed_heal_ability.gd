class_name BleedHealAbility
extends CharacterAbility
## Kasap: kanayan bir düşman ölünce can yeniler (bekleme süreli).

@export var heal: float = 1.0
@export var cooldown: float = 0.5


func on_enemy_killed(player: Player, enemy: Enemy) -> void:
	if not enemy.is_bleeding():
		return
	var s := state(player)
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(s.get("last", -99.0)) < cooldown:
		return
	s["last"] = now
	player.heal(heal)
