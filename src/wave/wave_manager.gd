class_name WaveManager
extends Node
## Dalga zamanlayıcısı ve (geçici) düşman doğurucu.
## Aşama 3: silahları test etmek için basit "Koşucu" düşmanlar kenarlardan gelir.
## Aşama 4'te: kırmızı X uyarısı, tür seçimi, gruplar, elit/boss dalgaları eklenecek.

signal wave_finished(wave: int)

const TEST_ENEMY_PATH := "res://data/enemies/runner.tres"

var config: WaveConfig
var wave: int = 0
var time_left: float = 0.0
var running: bool = false
var enemies_root: Node2D

var _last_whole_second: int = -1
var _spawn_accumulator: float = 0.0
var _test_enemy: EnemyData


func _ready() -> void:
	# preload yerine load: enemy.gd <-> wave_manager.gd döngüsel bağımlılığını önler
	_test_enemy = load(TEST_ENEMY_PATH) as EnemyData


func start_wave(p_wave: int) -> void:
	if config == null:
		config = RunState.get_config()
	wave = p_wave
	time_left = config.wave_duration(wave)
	_last_whole_second = -1
	_spawn_accumulator = 0.0
	running = true
	Events.wave_started.emit(wave, time_left)


func stop() -> void:
	running = false


func _process(delta: float) -> void:
	if not running:
		return
	time_left = maxf(time_left - delta, 0.0)
	var whole := ceili(time_left)
	if whole != _last_whole_second:   # HUD'u her karede değil, saniyede bir güncelle
		_last_whole_second = whole
		Events.wave_timer_changed.emit(time_left)
	if time_left <= 0.0:
		running = false
		Events.wave_finished.emit(wave)
		wave_finished.emit(wave)
		return
	_spawn_tick(delta)


func _spawn_tick(delta: float) -> void:
	if enemies_root == null:
		return
	_spawn_accumulator += delta * config.spawn_rate(wave, RunState.difficulty)
	while _spawn_accumulator >= 1.0:
		_spawn_accumulator -= 1.0
		if Enemy.active.size() >= config.max_alive_enemies:
			continue
		_spawn_enemy(_test_enemy)


func _spawn_enemy(data: EnemyData) -> void:
	var player := Game.get_player()
	var arena := Game.get_arena()
	if player == null or arena == null:
		return
	var e := Pools.spawn(data.scene, enemies_root) as Enemy
	e.setup(data, config.hp_multiplier(wave, RunState.difficulty), config.damage_multiplier(wave, RunState.difficulty))
	e.global_position = arena.random_edge_point(RunState.rng, player.global_position)
