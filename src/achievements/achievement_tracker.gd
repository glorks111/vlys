class_name AchievementTracker
extends Node
## Oyun sırasında başarım sayaçlarını tutar (Game sahnesine eklenir).
## Run'a ait sayaçlar RunState.ach içinde saklanır (kayıttan devam edince kaybolmaz).

var _damaged_this_wave: bool = false


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_damaged.connect(_on_player_damaged)
	Events.weapons_changed.connect(_on_weapons_changed)
	Events.wave_started.connect(_on_wave_started)
	_on_weapons_changed()


func _count(key: String, add: int = 1) -> int:
	var v := int(RunState.ach.get(key, 0)) + add
	RunState.ach[key] = v
	return v


func _on_enemy_killed(enemy: Node2D, _pos: Vector2) -> void:
	var e := enemy as Enemy
	if e == null:
		return
	match e.last_hit_source:
		&"melee":
			var n := _count("melee_kills")
			if n % 25 == 0:
				Achievements.report(&"run_melee_kills", n)
		&"turret":
			if RunState.character_id == &"engineer":
				var n := _count("turret_kills")
				if n % 10 == 0:
					Achievements.report(&"run_turret_kills", n)


func _on_player_damaged(_amount: float) -> void:
	_damaged_this_wave = true


func _on_wave_started(wave: int, _duration: float) -> void:
	_damaged_this_wave = false
	Achievements.report(&"reach_wave", wave)


func _on_weapons_changed() -> void:
	var families := {}
	var max_tier := 0
	var has_melee := false
	for w in RunState.weapons:
		families[w["family"]] = true
		max_tier = maxi(max_tier, int(w["tier"]))
		has_melee = has_melee or WeaponDB.is_melee_family(w["family"])
	if has_melee:
		RunState.ach["had_melee"] = 1
	Achievements.report(&"weapon_families", families.size())
	Achievements.report(&"max_tier", max_tier)


## Game, dalga bittiğinde (savaş alanı temizlenmeden önce) çağırır
func on_wave_finished(wave: int, player: Player) -> void:
	Achievements.report(&"run_melee_kills", int(RunState.ach.get("melee_kills", 0)))
	Achievements.report(&"run_turret_kills", int(RunState.ach.get("turret_kills", 0)))
	if int(RunState.ach.get("had_melee", 0)) == 0 and not RunState.weapons.is_empty():
		Achievements.report(&"ranged_only_wave", wave)
	if wave > 5 and not _damaged_this_wave:
		Achievements.report(&"no_damage_wave", 1)
	if player.hp <= 3.0 and not player.is_dead:
		Achievements.report(&"low_hp_wave", 1)


func on_victory() -> void:
	Achievements.report(&"wins", 1)
	Achievements.report(&"win_danger", RunState.danger)
