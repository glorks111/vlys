class_name KillStackAbility
extends CharacterAbility
## Tarikatçı: dalga içinde her öldürme hasarı biraz artırır (üst sınırlı); dalga sonunda sıfırlanır.

@export var per_kill_pct: float = 0.6
@export var max_pct: float = 80.0


func on_wave_start(player: Player) -> void:
	player.kill_stack_pct = 0.0


func on_enemy_killed(player: Player, _enemy: Enemy) -> void:
	var before := player.kill_stack_pct
	player.kill_stack_pct = minf(player.kill_stack_pct + per_kill_pct, max_pct)
	if before < 30.0 and player.kill_stack_pct >= 30.0:
		DangerLog.once("cultist", "[Vlys] Tarikatçı güçlendi")


func on_wave_end(player: Player) -> void:
	player.kill_stack_pct = 0.0
