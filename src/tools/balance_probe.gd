class_name BalanceProbe
extends Node
## Denge ölçümü (CI): godot res://src/game/game.tscn -- --balance=still|kite [--character=x] [--danger=n]
## Ölümsüzlük YOK. Seçimler/mağaza otomatik (açgözlü: parası yettiği her şeyi alır).
##   still: oyuncu ortada sabit durur (otomatik nişan silahlar ateş eder)
##   kite : oyuncu daire çizerek dolaşır
## Her dalga sonunda tek satır "[Denge]" yazar; ölünce/zaferde özet yazıp oyunu kapatır.

var mode := "still"
var _earned := 0
var _spent := 0
var _last_mat := 0
var _kills := 0
var _ttk_sum := 0.0
var _ttk_n := 0
var _taken := 0.0
var _healed := 0.0
var _last_hp := -1.0
var _min_hp_ratio := 1.0
var _peak_alive := 0
var _total_earned := 0
var _player: Player


func setup(p: Player, p_mode: String) -> void:
	_player = p
	mode = p_mode
	_last_mat = RunState.materials
	Events.materials_changed.connect(_on_materials)
	Events.enemy_killed.connect(_on_kill)
	Events.player_damaged.connect(func(a: float) -> void: _taken += a)
	Events.player_health_changed.connect(_on_hp)
	Events.wave_started.connect(func(_w: int, _d: float) -> void: _reset())
	Events.wave_finished.connect(_on_wave_finished)
	Events.player_died.connect(_on_died)
	print("[Denge] başladı | mod: %s | karakter: %s | tehlike: %d" % [mode, RunState.character_id, RunState.danger])


func _reset() -> void:
	_earned = 0
	_spent = 0
	_kills = 0
	_ttk_sum = 0.0
	_ttk_n = 0
	_taken = 0.0
	_healed = 0.0
	_min_hp_ratio = 1.0
	_peak_alive = 0
	_last_mat = RunState.materials
	if _player:
		_player.contact_attempts = 0
		_player.contact_hits = 0


func _process(_delta: float) -> void:
	_peak_alive = maxi(_peak_alive, Enemy.active.size())


func _on_materials(amount: int) -> void:
	var d := amount - _last_mat
	if d > 0:
		_earned += d
		_total_earned += d
	else:
		_spent -= d
	_last_mat = amount


func _on_kill(e: Node2D, _at: Vector2) -> void:
	_kills += 1
	var en := e as Enemy
	if en and en.spawn_frame > 0:   # fizik karesi = oyun zamanı (--fixed-fps'te gerçek zamandan bağımsız)
		_ttk_sum += float(Engine.get_physics_frames() - en.spawn_frame) / float(Engine.physics_ticks_per_second)
		_ttk_n += 1


func _on_hp(cur: float, mx: float) -> void:
	if _last_hp >= 0.0 and cur > _last_hp:
		_healed += cur - _last_hp
	_last_hp = cur
	if mx > 0.0:
		_min_hp_ratio = minf(_min_hp_ratio, cur / mx)


func _stats() -> String:
	var s := _player.stats
	return "can %d reg %.0f çal %.0f zırh %.0f hasar%% %.0f hız%% %.0f kaç %.0f" % [
		_player.max_hp, s.hp_regen, s.get_capped(&"life_steal"), s.armor, s.get_stat(&"damage_pct"),
		s.get_stat(&"attack_speed_pct"), s.get_capped(&"dodge")]


func _weapons() -> String:
	var parts: PackedStringArray = []
	for w in RunState.weapons:
		parts.append("%s%d" % [w["family"], int(w["tier"])])
	return ",".join(parts)


func _on_wave_finished(w: int) -> void:
	# Oyun süresi --fixed-fps ile hızlandırılmış olabilir: süreyi dalga uzunluğundan değil, sayaçlardan okuruz
	var avg_ttk := _ttk_sum / maxf(_ttk_n, 1)
	print("[Denge] d%02d | kazanılan %4d harcanan %4d kasa %4d | öldürme %4d ttk %.1fs | sağ kalan %3d tepe %3d | temas %4d/%4d | hasar %5.0f iyileşme %5.0f min_can %3.0f%% | sv %d | %s | %s" % [
		w, _earned, _spent, RunState.materials, _kills, avg_ttk, Enemy.active.size(), _peak_alive,
		_player.contact_hits, _player.contact_attempts, _taken, _healed, _min_hp_ratio * 100.0,
		RunState.level, _stats(), _weapons()])
	if RunState.is_final_wave():
		print("[Denge] SONUÇ | mod %s | zafer | toplam malzeme %d" % [mode, _total_earned])
		get_tree().quit()


func _on_died() -> void:
	print("[Denge] d%02d | ÖLDÜ | öldürme %d | sağ kalan %d | temas %d/%d | hasar %.0f iyileşme %.0f | sv %d | %s | %s" % [
		RunState.wave, _kills, Enemy.active.size(), _player.contact_hits, _player.contact_attempts, _taken, _healed,
		RunState.level, _stats(), _weapons()])
	print("[Denge] SONUÇ | mod %s | öldü dalga %d | toplam malzeme %d" % [mode, RunState.wave, _total_earned])
	get_tree().quit()
