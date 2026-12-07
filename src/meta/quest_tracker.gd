class_name QuestTracker
extends Node
## Oyun sırasında günlük görev ilerlemesini toplar (Game sahnesine eklenir).
## Öldürme sayaçları biriktirilip 10 sn'de bir / dalga sonunda Quests.add ile yazılır (her öldürmede kayıt yapılmasın).

var _pending: Dictionary = {}
var _flush_t: float = 0.0


func _ready() -> void:
	Quests.current()   # gün değiştiyse yeni görevler
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.combo_changed.connect(_on_combo)
	Events.wave_started.connect(_on_wave_started)
	Events.wave_finished.connect(func(_w: int) -> void: flush())
	Events.run_ended.connect(func(_v: bool) -> void: flush())


func _process(delta: float) -> void:
	_flush_t += delta
	if _flush_t >= 10.0:
		_flush_t = 0.0
		flush()


func _bump(ty: String, n: int = 1) -> void:
	_pending[ty] = int(_pending.get(ty, 0)) + n


func flush() -> void:
	if _pending.is_empty():
		return
	for ty: String in _pending:
		Quests.add(ty, int(_pending[ty]))
	_pending.clear()
	SaveManager.save_meta()


func _on_enemy_killed(enemy: Node2D, _pos: Vector2) -> void:
	var e := enemy as Enemy
	if e == null:
		return
	_bump("kills")
	if e.last_hit_source == &"melee":
		_bump("melee_kills")
	elif e.last_hit_source == &"ranged":
		_bump("ranged_kills")
	if e.is_boss():
		_bump("boss_kills")
	elif e.is_elite():
		_bump("elite_kills")


func _on_combo(count: int) -> void:
	if count >= 40 and count % 5 == 0:
		Quests.add("combo", count, "max")


func _on_wave_started(wave: int, _d: float) -> void:
	Quests.add("char_wave", wave, "max", String(RunState.character_id))
	if RunState.danger >= 3:
		Quests.add("danger_wave", wave, "max")
	if Weekly.active():
		Quests.add("weekly_wave", wave, "max")
	if RunState.endless:
		Quests.add("endless_wave", wave, "max")
