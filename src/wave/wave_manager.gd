class_name WaveManager
extends Node
## Dalga yöneticisi:
## - Geri sayım (süre WaveConfig'ten)
## - Düşman doğurma: SpawnTable'dan ağırlıklı tür seçimi, gruplar, kenarlardan
## - Doğmadan önce spawn_telegraph_time (1 sn) boyunca kırmızı X uyarısı
## - Elit dalgaları (SpawnTable.elite_waves + tehlike kademesine bağlı ihtimal / ek elit dalgaları)
## - Boss dalgaları (10: Ezici, 20: Sıfır Hasta, Tehlike 5: ikisi birden): süre bitse de boss ölene kadar sürer,
##   boss ölünce dalga hemen biter
## - Tehlike kademesi mekanikleri (DangerModifier): sürüler, çift boss, doğan düşmana etki
## - Düşman ayrışması (üst üste binmesin): ızgara tabanlı, her fizik karesinde
## Can/hasar/yoğunluk artış formülleri: data/difficulty/wave_config.tres

signal wave_finished(wave: int)

const SPAWN_TABLE_PATH := "res://data/enemies/spawn_table.tres"
const MARKER_SCENE := preload("res://src/enemies/spawn_marker.tscn")
const SEPARATION_CELL := 96.0
const SEPARATION_STRENGTH := 9.0
const MAX_SEPARATION_SPEED := 320.0

var config: WaveConfig
var spawn_table: SpawnTable
var wave: int = 0
var time_left: float = 0.0
var running: bool = false
var enemies_root: Node2D
var markers_root: Node2D

var _duration: float = 0.0
var _last_whole_second: int = -1
var _spawn_budget: float = 0.0
var _next_pick: EnemyData
var _pending: Array[Dictionary] = []   # {marker, data, count, timer, hp}
var _scheduled: Array[Dictionary] = []   # {data, count, at, label, hp}: dalganın belli anında gelecek gruplar
var _danger: DangerLevelData
var _rules: Dictionary = {}
var _pending_count: int = 0
var _elite_wave: bool = false
var _elite_queued: bool = false
var _surge_timer: float = 0.0
var _boss_wave: bool = false
var _boss_pending: int = 0           ## planlanmış/uyarısı süren ama henüz doğmamış boss
var bosses: Array[Enemy] = []        ## canlı boss'lar (HUD can barları buradan)
## Run olayları (kan ayı, lanetli dalga) her dalga başında yazar
var event_hp_mult: float = 1.0
var event_speed_mult: float = 1.0
var event_spawn_mult: float = 1.0
## Uyarlanabilir zorluk (oyuncunun performansına göre baskı)
var director := Director.new()
## Malzeme düşme ihtimali çarpanı: yönetmen doğmayı artırınca malzeme kartopu olmasın
static var drop_scale: float = 1.0
static var instance: WaveManager

## Test: --weak-bosses (CI'da boss canını düşürür)
static var test_boss_hp_scale: float = 1.0
## Test: boss dalgasında normal düşman doğmasın (otomatik oyuncu boss'a ulaşabilsin)
static var test_boss_only: bool = false
## Test: yalnızca bu türler doğsun (--new-enemies)
static var test_pool: Array[StringName] = []


func _ready() -> void:
	# preload yerine load: düşman sahneleri <-> bu script arasındaki döngüsel bağımlılığı önler
	spawn_table = load(SPAWN_TABLE_PATH) as SpawnTable
	Events.enemy_killed.connect(_on_enemy_killed)
	instance = self
	drop_scale = 1.0


func start_wave(p_wave: int) -> void:
	if config == null:
		config = RunState.get_config()
	wave = p_wave
	_duration = config.wave_duration(wave)
	time_left = _duration
	_last_whole_second = -1
	_spawn_budget = config.wave_start_budget + wave * 0.5   # dalga başında hemen bir kalabalık
	_surge_timer = config.surge_interval * 0.6
	_next_pick = null
	clear_pending()
	_danger = RunState.get_danger()
	_rules = RunState.danger_rules()
	director.setup(config)
	director.wave_start(wave)
	_elite_wave = not config.is_boss_wave(wave) and (spawn_table.is_elite_wave(
		wave, _danger, RunState.rng) or (RunState.endless and wave % 3 == 0))
	_elite_queued = false
	running = true
	for m in _danger.modifiers:
		m.wave_start(self, wave)
	bosses.clear()
	_boss_pending = 0
	_boss_wave = config.is_boss_wave(wave)
	if _boss_wave:
		_schedule_bosses()
	Events.wave_started.emit(wave, time_left)


## Boss dalgası: dalga başlar başlamaz boss gelir (Tehlike 5 final dalgasında iki farklı boss)
func _schedule_bosses() -> void:
	var final := config.is_final_boss_wave(wave)
	var main_boss := spawn_table.final_boss if final else spawn_table.mini_boss
	var hp_ratio := 1.0
	var double := final and _rules.has("double_boss")
	if double:
		hp_ratio = float(_rules["double_boss"])
	schedule_group(main_boss, 1, 0.97, "", hp_ratio)
	_boss_pending += 1
	if double:
		schedule_group(spawn_table.mini_boss, 1, 0.95, "", hp_ratio)
		_boss_pending += 1


func is_boss_wave() -> bool:
	return _boss_wave


func _alive_bosses() -> int:
	for i in range(bosses.size() - 1, -1, -1):
		if not is_instance_valid(bosses[i]) or not bosses[i].is_alive or not bosses[i].is_boss():
			bosses.remove_at(i)
	return bosses.size()


func _on_enemy_killed(enemy: Node2D, pos: Vector2) -> void:
	var e := enemy as Enemy
	if e == null:
		return
	if not e.is_boss():
		director.on_kill(float(Engine.get_physics_frames() - e.spawn_frame) / float(Engine.physics_ticks_per_second))
		return
	print("[Vlys] Boss yenildi: %s | dalga: %d" % [e.data.id, wave])
	Fx.explosion(pos, e.radius * 3.0)
	Fx.text(pos + Vector2(0, -e.radius * 2.0), tr("BOSS_DEFEATED"), Color("ffd84a"), true)
	Events.screen_shake_requested.emit(0.7, 0.5)
	bosses.erase(e)


func stop() -> void:
	running = false


func clear_pending() -> void:
	for p in _pending:
		Pools.despawn(p["marker"])
	_pending.clear()
	_pending_count = 0
	_scheduled.clear()


## Dalga süresinin "at_time_ratio" oranı kaldığında gelecek bir grup planlar (sürü, çift boss...)
func schedule_group(data: EnemyData, count: int, at_time_ratio: float, label: String = "", hp_ratio: float = 1.0) -> void:
	if data == null or count <= 0:
		return
	_scheduled.append({"data": data, "count": count, "at": at_time_ratio, "label": label, "hp": hp_ratio})


func find_enemy(id: StringName) -> EnemyData:
	for e in spawn_table.enemies:
		if e.id == id:
			return e
	if spawn_table.elite and spawn_table.elite.id == id:
		return spawn_table.elite
	return null


func _process(delta: float) -> void:
	if not running:
		return
	time_left = maxf(time_left - delta, 0.0)
	var whole := ceili(time_left)
	if whole != _last_whole_second:   # HUD'u her karede değil, saniyede bir güncelle
		_last_whole_second = whole
		Events.wave_timer_changed.emit(time_left)
	var boss_alive := _boss_wave and (_boss_pending > 0 or _alive_bosses() > 0)
	if _boss_wave and not boss_alive:
		_finish()   # boss(lar) yenildi: dalga hemen biter
		return
	if time_left <= 0.0 and not boss_alive:
		_finish()
		return
	director.update(delta, Game.get_player())
	drop_scale = 1.0 / director.spawn_mult()
	if time_left > 1.0 and not (_boss_wave and test_boss_only):   # son saniyede yeni düşman doğmasın
		_spawn_tick(delta)
		_surge_tick(delta)
	_tick_pending(delta)
	if _elite_wave and not _elite_queued and time_left <= _duration * 0.6:
		_elite_queued = true
		_queue_group(spawn_table.elite, 1)
	for i in range(_scheduled.size() - 1, -1, -1):
		var s: Dictionary = _scheduled[i]
		if time_left <= _duration * float(s["at"]):
			_scheduled.remove_at(i)
			_queue_group(s["data"], s["count"], s["hp"])
			if s["label"] != "":
				print("[Vlys] %s geldi | dalga: %d | %d düşman" % [s["label"], wave, s["count"]])


# ---------------- Doğurma ----------------

func _finish() -> void:
	running = false
	clear_pending()
	bosses.clear()
	Events.wave_finished.emit(wave)
	wave_finished.emit(wave)


func _spawn_tick(delta: float) -> void:
	if enemies_root == null or spawn_table == null:
		return
	var alive := Enemy.active.size() + _pending_count
	if alive >= config.max_alive_enemies:
		return
	var rate := config.spawn_rate(wave, RunState.danger) * event_spawn_mult * director.spawn_mult()
	if _boss_wave and not bosses.is_empty():
		rate *= config.boss_wave_spawn_multiplier
	_spawn_budget += delta * rate
	if _next_pick == null and not test_pool.is_empty():
		_next_pick = find_enemy(test_pool[RunState.rng.randi() % test_pool.size()])
	if _next_pick == null:
		_next_pick = spawn_table.pick(wave, RunState.rng, _rules)
	if _next_pick == null:
		return
	var group := config.group_size(_next_pick.group_size, wave)
	if _spawn_budget >= group:
		_spawn_budget -= group
		_queue_group(_next_pick, mini(group, config.max_alive_enemies - alive))
		_next_pick = null


## Aralıklarla tek noktadan kalabalık grup (dalganın türlerinden karışık değil: tek tür)
func _surge_tick(delta: float) -> void:
	if config.surge_interval <= 0.0 or time_left < 4.0:
		return
	_surge_timer -= delta
	if _surge_timer > 0.0:
		return
	_surge_timer = config.surge_interval * RunState.rng.randf_range(0.85, 1.15)
	var room := config.max_alive_enemies - Enemy.active.size() - _pending_count
	var n := mini(config.surge_size(wave, RunState.danger), room)
	if n < 3:
		return
	var data := spawn_table.pick(wave, RunState.rng, _rules)
	if data and data.behavior != EnemyData.Behavior.CHASER:
		data = find_enemy(&"runner")   # sürüler çoğunlukla koşucu
	_queue_group(data, n)
	DangerLog.once("surge", "[Vlys] Zombi dalgalanması | dalga: %d | %d düşman" % [wave, n])


func _queue_group(data: EnemyData, count: int, hp_ratio: float = 1.0) -> void:
	var player := Game.get_player()
	var arena := Game.get_arena()
	if player == null or arena == null or data == null or count <= 0:
		return
	var pos := arena.random_edge_point(RunState.rng, player.global_position, 380.0, 80.0)
	# Bir kısmı oyuncunun çevresindeki halkada doğar (X işaretiyle önceden belli): kaçarak hep uzak kalmak olmasın
	if RunState.rng.randf() < config.near_spawn_chance(wave):
		pos = arena.clamp_inside(player.global_position + Vector2.from_angle(RunState.rng.randf() * TAU) \
				* RunState.rng.randf_range(config.near_spawn_min, config.near_spawn_max), 80.0)
	var telegraph := telegraph_time()
	if data.behavior == EnemyData.Behavior.DIGGER:   # kazıcı: oyuncunun yakınında yerden çıkar
		pos = arena.clamp_inside(player.global_position + Vector2.from_angle(RunState.rng.randf() * TAU) * RunState.rng.randf_range(210.0, 320.0), 60.0)
		telegraph *= 1.5
	var marker := Pools.spawn(MARKER_SCENE, markers_root if markers_root else enemies_root) as SpawnMarker
	marker.global_position = pos
	_pending.append({"marker": marker, "data": data, "count": count, "timer": telegraph, "hp": hp_ratio})
	_pending_count += count


func _tick_pending(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		var p := _pending[i]
		p["timer"] = float(p["timer"]) - delta
		if p["timer"] > 0.0:
			continue
		var marker: SpawnMarker = p["marker"]
		var data: EnemyData = p["data"]
		var count: int = p["count"]
		var hp_ratio: float = p["hp"]
		var spread := 18.0 * sqrt(float(count))
		for j in count:
			var offset := Vector2.from_angle(RunState.rng.randf() * TAU) * RunState.rng.randf() * spread
			var at := marker.global_position + offset
			if data.behavior == EnemyData.Behavior.LEECH and not test_pool.is_empty() and Game.get_player():
				at = Game.get_player().global_position + Vector2.from_angle(RunState.rng.randf() * TAU) * 30.0   # test: doğrudan temas
			var e := spawn_enemy_now(data, at)
			if e and hp_ratio != 1.0:
				e.max_hp *= hp_ratio
				e.hp = e.max_hp
			if e and data.behavior == EnemyData.Behavior.DIGGER and j == 0:
				RingFx.spawn(marker.global_position, 70.0, Color("8a6a3a"))
				DangerLog.once("digger", "[Vlys] Kazıcı yerden çıktı")
			if e and data.behavior == EnemyData.Behavior.ELITE:
				print("[Vlys] Elit doğdu | dalga: %d" % wave)
			if e and e.is_boss():
				_boss_pending = maxi(_boss_pending - 1, 0)
				bosses.append(e)
				print("[Vlys] Boss doğdu: %s | dalga: %d | can: %d" % [data.id, wave, e.max_hp])
				Events.boss_spawned.emit(e)
		Pools.despawn(marker)
		_pending_count -= count
		_pending.remove_at(i)


func telegraph_time() -> float:
	var d := _danger if _danger else RunState.get_danger()
	return config.spawn_telegraph_time * d.telegraph_multiplier


## Hemen (uyarısız) düşman doğurur. Bölünen düşmanlar da bunu kullanır.
func spawn_enemy_now(data: EnemyData, pos: Vector2) -> Enemy:
	if enemies_root == null or data == null or data.scene == null:
		return null
	var e := Pools.spawn(data.scene, enemies_root) as Enemy
	var hp_mult := config.hp_multiplier(wave, RunState.danger)
	if data.behavior == EnemyData.Behavior.BOSS:
		hp_mult = config.boss_hp_multiplier(wave, RunState.danger) * test_boss_hp_scale
	if data.behavior != EnemyData.Behavior.BOSS:
		hp_mult *= event_hp_mult * director.hp_mult()
	e.setup(data, hp_mult, config.damage_multiplier(wave, RunState.danger), config.speed_multiplier(wave) * event_speed_mult)
	if _danger:
		for m in _danger.modifiers:
			m.enemy_spawned(e)
	var arena := Game.get_arena()
	e.global_position = arena.clamp_inside(pos, data.radius) if arena else pos
	return e


# ---------------- Ayrışma (üst üste binmeyi önler) ----------------

func _physics_process(_delta: float) -> void:
	var list := Enemy.active
	if list.is_empty():
		return
	var grid := {}
	for e in list:
		var key := Vector2i(floori(e.global_position.x / SEPARATION_CELL), floori(e.global_position.y / SEPARATION_CELL))
		if grid.has(key):
			grid[key].append(e)
		else:
			grid[key] = [e]
	for e in list:
		var push := Vector2.ZERO
		var c := Vector2i(floori(e.global_position.x / SEPARATION_CELL), floori(e.global_position.y / SEPARATION_CELL))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var cell: Variant = grid.get(c + Vector2i(dx, dy))
				if cell == null:
					continue
				for o: Enemy in cell:
					if o == e:
						continue
					var d := e.global_position - o.global_position
					var min_d := (e.radius + o.radius) * 0.9
					var dist2 := d.length_squared()
					if dist2 >= min_d * min_d:
						continue
					if dist2 < 0.01:
						push += Vector2.from_angle(randf() * TAU)
						continue
					var dist := sqrt(dist2)
					push += d / dist * (min_d - dist) * (o.mass / (e.mass + o.mass)) * 2.0
		e.separation = (push * SEPARATION_STRENGTH).limit_length(MAX_SEPARATION_SPEED)
