class_name PlayerActions
extends Node2D
## Oyuncunun aktif yetenekleri (Player'ın çocuğu, top_level: dünya koordinatında çizer):
## - ÖFKE / ULTİ: öldürdükçe ve hasar aldıkça dolar; dolunca karakterin UltimateAbility'si kullanılır.
## - KAÇIŞ (dash): kısa atılma + kısa dokunulmazlık. HUD butonu, çift dokunma veya Boşluk/Shift.
## - KOMBO: hasar almadan art arda öldürme. 50+ malzeme bonusu, her 100'de kısa yavaş çekim.

const RAGE_MAX := 100.0
const RAGE_PER_KILL := 0.45
const RAGE_KILL_DECAY := 0.15   ## öldürme öfkesi ÷(1 + bu × (dalga-1)): d12'de ×0,38
const RAGE_PER_ELITE := 8.0
const RAGE_PER_BOSS_HIT := 0.0
const RAGE_ON_DAMAGE := 3.0
const DASH_SPEED := 1450.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 3.2
const DASH_INVULN := 0.2
const COMBO_TIMEOUT := 3.0

var player: Player
var rage: float = 0.0
var combo: int = 0
var best_combo: int = 0
var ult_active: bool = false
var ult_state: Dictionary = {}
var _combo_t: float = 0.0
var _dash_cd: float = 0.0
var _dash_t: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _trail: Array = []   # {p, a}


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = 4
	player = get_parent() as Player
	Events.enemy_killed.connect(_on_enemy_killed)


# ---------------- Öfke / Ulti ----------------

func ultimate() -> UltimateAbility:
	return player.character.ultimate if player and player.character else null


func add_rage(v: float) -> void:
	if ult_active:
		return
	var was_full := rage >= RAGE_MAX
	rage = clampf(rage + v * (1.0 + player.stats.luck / 400.0), 0.0, RAGE_MAX)
	Events.rage_changed.emit(rage, RAGE_MAX)
	if not was_full and rage >= RAGE_MAX:
		Fx.text(player.global_position + Vector2(0, -90), tr("RAGE_READY"), Color("ff7a4a"), true)


func try_ultimate() -> void:
	var u := ultimate()
	if u == null or ult_active or rage < RAGE_MAX or not player.controls_enabled or player.is_dead:
		return
	ult_active = true
	ult_state = {"t": 0.0}
	rage = 0.0
	Events.rage_changed.emit(rage, RAGE_MAX)
	u.activate(player, ult_state)
	Fx.text(player.global_position + Vector2(0, -100), tr(u.name_key), u.color, true)
	Events.screen_shake_requested.emit(0.3, 0.25)
	Settings.vibrate(60)
	Sfx.play(&"ulti")
	print("[Vlys] Ulti: %s" % u.name_key)


func _end_ultimate() -> void:
	if not ult_active:
		return
	ult_active = false
	var u := ultimate()
	if u:
		u.end(player, ult_state)
	ult_state = {}


# ---------------- Kaçış ----------------

func dash_cooldown_left() -> float:
	return _dash_cd


func try_dash() -> void:
	if _dash_cd > 0.0 or not player.controls_enabled or player.is_dead:
		return
	var dir := player.get_input_direction()
	if dir.length() < 0.2:
		dir = player.velocity.normalized() if player.velocity.length() > 20.0 else Vector2(player.visual.facing, 0.0)
	_dash_dir = dir.normalized()
	_dash_t = DASH_TIME
	_dash_cd = DASH_COOLDOWN * (player.character.dash_cooldown_multiplier if player.character else 1.0)
	player.grant_invulnerability(DASH_INVULN)
	Sfx.play(&"dash")
	DangerLog.once("dash", "[Vlys] Kaçış manevrası")


## Player fizik adımında okur: atılma sürüyorsa hız vektörü
func dash_velocity() -> Vector2:
	return _dash_dir * DASH_SPEED if _dash_t > 0.0 else Vector2.ZERO


func dash_ratio() -> float:
	var full := DASH_COOLDOWN * (player.character.dash_cooldown_multiplier if player.character else 1.0)
	return 1.0 - _dash_cd / full


# ---------------- Kombo ----------------

func _on_enemy_killed(enemy: Node2D, _pos: Vector2) -> void:
	var e := enemy as Enemy
	if e == null or player.is_dead:
		return
	# Geç dalgada zombi sayısı katlanır: öldürme başına öfke dalgayla azalır (ulti sürekli dolu olmasın)
	add_rage(RAGE_PER_ELITE if e.is_elite() else RAGE_PER_KILL / (1.0 + RAGE_KILL_DECAY * float(maxi(RunState.wave - 1, 0))))
	combo += 1
	_combo_t = COMBO_TIMEOUT
	best_combo = maxi(best_combo, combo)
	RunState.combo_bonus = 0.2 if combo >= 50 else 0.0
	Events.combo_changed.emit(combo)
	if combo % 25 == 0:
		Sfx.play(&"combo", 0.0, 1.0 + minf(float(combo) / 400.0, 0.5), 0.0)
	if combo % 100 == 0:
		_slow_motion()
		print("[Vlys] Kombo %d" % combo)


func on_damaged() -> void:
	add_rage(RAGE_ON_DAMAGE)
	_break_combo()


func _break_combo() -> void:
	if combo == 0:
		return
	combo = 0
	RunState.combo_bonus = 0.0
	Events.combo_changed.emit(0)


func _slow_motion() -> void:
	Engine.time_scale = 0.35
	get_tree().create_timer(0.45, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


func on_wave_end() -> void:
	_end_ultimate()
	_break_combo()
	_dash_t = 0.0
	Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ---------------- Döngü ----------------

func _physics_process(delta: float) -> void:
	if player.auto_move and player.controls_enabled:   # test: ulti dolunca kullan, ara sıra kaç
		if rage >= RAGE_MAX:
			try_ultimate()
		if _dash_cd <= 0.0 and randf() < 0.01:
			try_dash()
	elif player.bot_abilities and player.controls_enabled:   # denge botu: ulti dolunca, sarılınca kaç
		if rage >= RAGE_MAX:
			try_ultimate()
		if _dash_cd <= 0.0 and Combat.enemies_in_circle(player.global_position, 110.0).size() >= 4:
			try_dash()
	if _dash_t > 0.0:
		_dash_t -= delta
		_trail.append({"p": player.global_position, "a": 0.55})
	if _dash_cd > 0.0:
		_dash_cd = maxf(_dash_cd - delta, 0.0)
		Events.dash_changed.emit(dash_ratio())
	if combo > 0:
		_combo_t -= delta
		if _combo_t <= 0.0:
			_break_combo()
	if ult_active:
		var u := ultimate()
		if u == null or not u.tick(player, ult_state, delta) or player.is_dead:
			_end_ultimate()
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i]["a"] = float(_trail[i]["a"]) - delta * 2.5
		if _trail[i]["a"] <= 0.0:
			_trail.remove_at(i)
	if ult_active or not _trail.is_empty():
		queue_redraw()
	elif _was_drawing:
		queue_redraw()
	_was_drawing = ult_active or not _trail.is_empty()


var _was_drawing: bool = false


func _draw() -> void:
	for t in _trail:
		var col := player.character.color if player.character else Color.WHITE
		draw_circle(t["p"] + Vector2(0, -20), 22.0, Color(col, float(t["a"]) * 0.5))
	if ult_active:
		var u := ultimate()
		if u:
			u.draw(self, player, ult_state)


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_SPACE, KEY_SHIFT:
			try_dash()
		KEY_Q, KEY_E:
			try_ultimate()
