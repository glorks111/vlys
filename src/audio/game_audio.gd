class_name GameAudio
extends Node
## Oyun sahnesinin ses yönetmeni: olaylara (Events) bağlanıp efekt, müzik geçişi,
## hitstop ve titreşimi tetikler. Silah/patlama gibi doğrudan sesler ilgili kodda çalınır.

var _hit_ms: int = 0
var _boss_music: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.damage_dealt.connect(_on_damage_dealt)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.boss_spawned.connect(_on_boss_spawned)
	Events.wave_started.connect(_on_wave_started)
	Events.wave_finished.connect(_on_wave_finished)
	Events.level_up.connect(func(_l: int) -> void: Sfx.play(&"level_up"))
	Events.player_damaged.connect(_on_player_damaged)
	Events.run_ended.connect(_on_run_ended)
	Sfx.music(&"game")


func _on_damage_dealt(_at: Vector2, _amount: int, is_crit: bool) -> void:
	if is_crit:
		Sfx.play(&"crit")
		return
	var now := Time.get_ticks_msec()
	if now - _hit_ms > 70:   # yüzlerce vuruş üst üste binmesin
		_hit_ms = now
		Sfx.play(&"hit_flesh", 0.0, 1.0, 0.15)


func _on_enemy_killed(enemy: Node2D, _at: Vector2) -> void:
	var e := enemy as Enemy
	if e and e.is_boss():
		Sfx.play(&"explosion", 2.0, 0.7)
		Sfx.play(&"boss_roar", 0.0, 1.3)
		GameFeel.hitstop(0.18)
		Settings.vibrate(120)
		return
	if e and e.data and e.data.behavior == EnemyData.Behavior.ELITE:
		Sfx.play(&"splat", 4.0, 0.8)
		GameFeel.hitstop(0.07)
		Settings.vibrate(45)
	Sfx.zombie_death()


func _on_boss_spawned(_enemy: Node2D) -> void:
	Sfx.play(&"boss_warning")
	Sfx.play(&"boss_roar")
	Settings.vibrate(150)
	if not _boss_music:
		_boss_music = true
		Sfx.music(&"boss")


func _on_wave_started(_wave: int, _duration: float) -> void:
	Sfx.play(&"wave_start")


func _on_wave_finished(_wave: int) -> void:
	Sfx.play(&"wave_end")
	if _boss_music:
		_boss_music = false
		Sfx.music(&"game")


func _on_player_damaged(_amount: float) -> void:
	Sfx.play(&"player_hurt")   # hitstop yok: kalabalıkta sık hasar takılma gibi hissettiriyordu


func _on_run_ended(victory: bool) -> void:
	Audio.stop_music(0.8)
	Sfx.play(&"victory" if victory else &"game_over")
