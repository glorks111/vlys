class_name WaveManager
extends Node
## Dalga yöneticisi:
## - Geri sayım (süre WaveConfig'ten)
## - Düşman doğurma: SpawnTable'dan ağırlıklı tür seçimi, gruplar, kenarlardan
## - Doğmadan önce spawn_telegraph_time (1 sn) boyunca kırmızı X uyarısı
## - Elit dalgaları (SpawnTable.elite_waves + tehlike kademesine bağlı ihtimal / ek elit dalgaları)
## - Boss dalgaları (4 İtfaiyeci, 8 Asit Kusan, 12 Kasap Şefi, 16 Nekro-Parazit, 20 Kıyamet Lordu;
##   Sonsuz Mod'da 25, 30, 35... mutant boss'lar): geri sayım DURUR, dalga yalnızca boss(lar) ölünce biter.
##   Boss ölünce 2 sn kutlama + Boss Sandığı (dalga arasında ücretsiz epik/efsanevi seçim), sonra market.
##   Boss canı dinamik: WaveConfig.boss_hp (oyuncunun silah DPS'i + dalga eğrisi + tehlike).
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
var _dmg_sum: float = 0.0           ## bu dalgada boss gelmeden önce zombilere verilen gerçek hasar
var _dmg_time: float = 0.0
var _prev_dps: float = 0.0           ## önceki dalganın ölçümü (boss hemen gelirse)
var _boss_phase: bool = false        ## boss dalgasında süre bitti, boss(lar) sahada: sayaç durur
var _boss_pending: int = 0           ## planlanmış/uyarısı süren ama henüz doğmamış boss
var _elapsed: float = 0.0            ## boss aşamasında geçen süre
var _celebrate: float = -1.0         ## boss yenildikten sonra dalga bitene kadar kalan kutlama süresi
var _last_boss_pos: Vector2 = Vector2.ZERO
const CELEBRATE_TIME := 2.0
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
## Test: boss dalgasında normal aşamayı atla, boss hemen gelsin (--boss-now; ekran görüntüleri)
static var test_boss_now: bool = false
## Test: yalnızca bu türler doğsun (--new-enemies)
static var test_pool: Array[StringName] = []


func _ready() -> void:
	# preload yerine load: düşman sahneleri <-> bu script arasındaki döngüsel bağımlılığı önler
	spawn_table = load(SPAWN_TABLE_PATH) as SpawnTable
	Events.enemy_killed.connect(_on_enemy_killed)
	instance = self
	drop_scale = 1.0
	Events.damage_dealt.connect(_on_damage_dealt)
	BossBrain.shielded.clear()


func start_wave(p_wave: int) -> void:
	if config == null:
		config = RunState.get_config()
	wave = p_wave
	_duration = config.wave_duration(wave)
	time_left = _duration
	_last_whole_second = -1
	_elapsed = 0.0
	_celebrate = -1.0
	if _dmg_time >= 8.0:
		_prev_dps = _dmg_sum / _dmg_time
	_dmg_sum = 0.0
	_dmg_time = 0.0
	_spawn_budget = config.wave_start_budget + wave * 0.5   # dalga başında hemen bir kalabalık
	_surge_timer = config.surge_interval * 0.6
	_next_pick = null
	clear_pending()
	_danger = RunState.get_danger()
	_rules = RunState.danger_rules()
	if RunState.endless and wave > config.total_waves:
		_rules = _endless_rules(wave)
	var new_curse := EndlessCurse.setup(wave)
	var new_adapt := Adaptation.setup(wave)
	if RunState.endless and wave > config.total_waves:
		Adaptation.apply_rules(_rules)
	director.setup(config)
	director.wave_start(wave)
	_elite_wave = not config.is_boss_wave(wave) and (spawn_table.is_elite_wave(
		wave, _danger, RunState.rng) or (RunState.endless and wave % 2 == 1))
	_elite_queued = false
	running = true
	for m in _danger.modifiers:
		m.wave_start(self, wave)
	bosses.clear()
	_boss_pending = 0
	_boss_wave = config.is_boss_wave(wave)
	_boss_phase = false
	Events.wave_started.emit(wave, time_left)
	if new_curse != &"":
		_announce_curse(new_curse)
	elif new_adapt != &"" and Game.current and Game.current.hud:   # aynı anda iki duyuru üst üste binmesin
		Game.current.hud.announce(tr("ADAPT_NEW").format({"name": Adaptation.title(new_adapt), "n": roundi(Adaptation.resist * 100.0)}), Color("ff9a3a"))
	if _boss_wave and (test_boss_only or test_boss_now):   # test: normal aşamayı atla, boss hemen gelsin
		_begin_boss_phase()


func _on_damage_dealt(_at: Vector2, amount: int, _crit: bool) -> void:
	if running and not _boss_phase:
		_dmg_sum += amount


## Oyuncunun zombilere saniyede verdiği gerçek hasar (bu dalganın normal aşaması; kısaysa önceki dalga)
func measured_dps() -> float:
	if _dmg_time >= 8.0:
		return _dmg_sum / _dmg_time
	return _prev_dps


## Sonsuz Mod: zırhlı / kalkanlı / şişko / kazıcı zombiler dalga dalga daha sık çıkar
func _endless_rules(w: int) -> Dictionary:
	var r := _rules.duplicate()
	var k := 1.0 + minf(config.endless_heavy_weight_per_wave * float(w - config.total_waves), config.endless_heavy_weight_max)
	for id: String in ["armored", "riot", "fatty", "digger", "bloater"]:
		r["weight_" + id] = float(r.get("weight_" + id, 1.0)) * k
	return r


func _announce_curse(c: StringName) -> void:
	var names := []
	for a: StringName in EndlessCurse.active:
		names.append(EndlessCurse.title(a))
	if Game.current and Game.current.hud:
		Game.current.hud.announce(tr("CURSE_NEW").format({"name": EndlessCurse.title(c)}), Color("c060ff"))
	print("[Vlys] Sonsuz lanet: %s | etkin: %s" % [String(c), ", ".join(names)])


## Boss dalgası, 2. aşama: dalga süresi bitti. Normal zombiler temizlenir, boss(lar) gelir
## (BossBalance.plan: Tehlike 5 finalde ikili, sonsuzda mutantlar). Sayaç durur, dalga boss ölünce biter.
func _begin_boss_phase() -> void:
	_boss_phase = true
	_elapsed = 0.0
	time_left = 0.0
	_scheduled.clear()
	clear_pending()
	for e in Enemy.active.duplicate():
		if e.is_alive and not e.is_boss():
			e.remove_silently()
	_spawn_budget = 0.0
	_surge_timer = config.surge_interval
	for b: Dictionary in BossBalance.plan(wave, config, _rules, RunState.rng):
		_queue_group(b["data"], 1, b["hp"], {"mut": b["mut"], "name": b["name"]})
		_boss_pending += 1
	var player := Game.get_player()
	if player:
		Fx.text(player.global_position + Vector2(0, -120), tr("BOSS_INCOMING"), Color("ff4f5e"), true)
	Events.screen_shake_requested.emit(0.5, 0.4)
	Sfx.play(&"scream", 0.0, 0.5)
	Events.boss_phase_started.emit(wave)
	print("[Vlys] Boss aşaması başladı | dalga: %d" % wave)


func is_boss_wave() -> bool:
	return _boss_wave


func is_boss_phase() -> bool:
	return _boss_phase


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
	RunState.boss_kills += 1
	print("[Vlys] Boss yenildi: %s | dalga: %d" % [e.data.id, wave])
	_last_boss_pos = pos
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
func schedule_group(data: EnemyData, count: int, at_time_ratio: float, label: String = "", hp_ratio: float = 1.0, extra: Dictionary = {}) -> void:
	if data == null or count <= 0:
		return
	_scheduled.append({"data": data, "count": count, "at": at_time_ratio, "label": label, "hp": hp_ratio, "extra": extra})


## Dalganın kalan süresi (planlı gruplar için); boss aşamasında 0
func _clock_left() -> float:
	return 0.0 if _boss_phase else time_left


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
	if _boss_phase:
		_elapsed += delta   # boss aşaması: geri sayım durur (HUD "BOSS'U YOK ET" yazar)
	else:
		_dmg_time += delta
		time_left = maxf(time_left - delta, 0.0)
		var whole := ceili(time_left)
		if whole != _last_whole_second:   # HUD'u her karede değil, saniyede bir güncelle
			_last_whole_second = whole
			Events.wave_timer_changed.emit(time_left)
	if _celebrate >= 0.0:
		_celebrate -= delta
		if _celebrate <= 0.0:
			_finish()
		return
	if _boss_phase:
		if _boss_pending <= 0 and _alive_bosses() == 0:
			_begin_celebration()   # boss(lar) yenildi: kutlama + sandık, sonra dalga biter
			return
	elif time_left <= 0.0:
		if _boss_wave:
			_begin_boss_phase()   # süre bitti: şimdi boss
		else:
			_finish()
		return
	director.update(delta, Game.get_player())
	drop_scale = 1.0 / director.spawn_mult()
	if (time_left > 1.0 or _boss_phase) and not (_boss_wave and test_boss_only):   # son saniyede yeni düşman doğmasın
		_spawn_tick(delta)
		_surge_tick(delta)
	_tick_pending(delta)
	if _elite_wave and not _elite_queued and time_left <= _duration * 0.6:
		_elite_queued = true
		_queue_group(spawn_table.elite, config.elite_count(wave))
	for i in range(_scheduled.size() - 1, -1, -1):
		var s: Dictionary = _scheduled[i]
		if _clock_left() <= _duration * float(s["at"]):
			_scheduled.remove_at(i)
			_queue_group(s["data"], s["count"], s["hp"], s["extra"])
			if s["label"] != "":
				print("[Vlys] %s geldi | dalga: %d | %d düşman" % [s["label"], wave, s["count"]])


## Boss yenildi: 2 sn kutlama, düştüğü yerde altın Boss Sandığı (otomatik toplanır), oyuncu dokunulmaz
func _begin_celebration() -> void:
	_celebrate = CELEBRATE_TIME
	clear_pending()
	var player := Game.get_player()
	if player:
		player.grant_invulnerability(CELEBRATE_TIME + 0.5)
	RunState.boss_chests += 1 + Weekly.extra_boss_chests()
	if Game.current:
		BossChest.spawn(_last_boss_pos, Game.current.pickups_root)
	Sfx.play(&"victory", -4.0)
	print("[Vlys] Boss sandığı düştü | dalga: %d" % wave)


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
	if _boss_phase and alive >= _boss_alive_cap():
		return   # süresiz boss aşamasında zombiler birikmesin
	var rate := config.spawn_rate(wave, RunState.danger) * event_spawn_mult * director.spawn_mult()
	if _boss_phase:
		rate *= config.boss_easy_spawn_multiplier if config.is_easy_boss_wave(wave) else config.boss_wave_spawn_multiplier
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
## Boss aşamasında canlı normal zombi tavanı (ilk boss'larda çok düşük)
func _boss_alive_cap() -> int:
	if config.is_easy_boss_wave(wave):
		return config.boss_easy_alive_cap
	return config.boss_wave_alive_base + roundi(config.boss_wave_alive_per_wave * wave)


func _surge_tick(delta: float) -> void:
	if config.surge_interval <= 0.0 or (time_left < 4.0 and not _boss_phase):
		return
	if _boss_phase and config.is_easy_boss_wave(wave):
		return   # ilk boss'larda sürü yok
	_surge_timer -= delta
	if _surge_timer > 0.0:
		return
	_surge_timer = config.surge_interval * RunState.rng.randf_range(0.85, 1.15)
	var room := config.max_alive_enemies - Enemy.active.size() - _pending_count
	if _boss_phase:
		room = mini(room, _boss_alive_cap() - Enemy.active.size() - _pending_count)
	var n := mini(config.surge_size(wave, RunState.danger), room)
	if n < 3:
		return
	var data := spawn_table.pick(wave, RunState.rng, _rules)
	if data and data.behavior != EnemyData.Behavior.CHASER:
		data = find_enemy(&"runner")   # sürüler çoğunlukla koşucu
	_queue_group(data, n)
	DangerLog.once("surge", "[Vlys] Zombi dalgalanması | dalga: %d | %d düşman" % [wave, n])


func _queue_group(data: EnemyData, count: int, hp_ratio: float = 1.0, extra: Dictionary = {}) -> void:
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
	_pending.append({"marker": marker, "data": data, "count": count, "timer": telegraph, "hp": hp_ratio, "extra": extra})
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
			if data.behavior == EnemyData.Behavior.BOSS:
				var ex: Dictionary = p.get("extra", {})
				spawn_boss(data, at, hp_ratio, ex.get("mut", []), ex.get("name", ""))
				_boss_pending = maxi(_boss_pending - 1, 0)
				continue
			var e := spawn_enemy_now(data, at)
			if e and hp_ratio != 1.0:
				e.max_hp *= hp_ratio
				e.hp = e.max_hp
			if e and data.behavior == EnemyData.Behavior.DIGGER and j == 0:
				RingFx.spawn(marker.global_position, 70.0, Color("8a6a3a"))
				DangerLog.once("digger", "[Vlys] Kazıcı yerden çıktı")
			if e and data.behavior == EnemyData.Behavior.ELITE:
				print("[Vlys] Elit doğdu | dalga: %d" % wave)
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
		# Dinamik boss canı: oyuncunun silah DPS'i + dalga eğrisi + tehlike (WaveConfig.boss_hp)
		var pdps := BossBalance.player_dps(Game.get_player())
		var hp := config.boss_hp(data.boss_ttk, wave, RunState.danger, pdps)
		var real := measured_dps()
		if real > 0.0:
			# Gerçek hasara göre band: en az floor (boss erimesin), en çok floor × tavan (sonsuzda 10 dk sürmesin).
			# Hedef: boss savaşı build'e göre ~40-90 sn (kullanıcı: "30. dalga boss'u 10 dk sürdü").
			var floor_hp := real * config.boss_measured_share * data.boss_ttk * RunState.get_danger().enemy_hp_multiplier
			hp = clampf(hp, floor_hp, floor_hp * config.boss_measured_ceiling)
		print("[Vlys] Boss canı: %d | ölçülen gerçek dps %d" % [int(hp), int(real)])
		if test_boss_hp_scale < 1.0:   # test: ölçekle ve oyuncunun ~10 sn'de kesebileceği cana sınırla
			hp = minf(hp * test_boss_hp_scale, maxf(pdps, 40.0 if config.is_final_boss_wave(wave) else 25.0) * 10.0)   # final boss tek vuruşta ölmesin (klon testi)
		hp_mult = hp / maxf(data.max_hp, 1.0)
	else:
		hp_mult *= event_hp_mult * director.hp_mult()
	e.setup(data, hp_mult, config.damage_multiplier(wave, RunState.danger), config.speed_multiplier(wave) * event_speed_mult)
	if _danger:
		for m in _danger.modifiers:
			m.enemy_spawned(e)
	var arena := Game.get_arena()
	e.global_position = arena.clamp_inside(pos, data.radius) if arena else pos
	return e


## Boss doğurur ve kaydeder (HUD can barı, dalga sonu). Apex klonu da bunu kullanır.
func spawn_boss(data: EnemyData, pos: Vector2, hp_ratio: float = 1.0, muts: Array = [], name_key: String = "", clone: bool = false) -> Enemy:
	var e := spawn_enemy_now(data, pos)
	if e == null:
		return null
	e.max_hp *= hp_ratio
	e.hp = e.max_hp
	var grow := config.endless_boss_size(wave, BossBalance.ENDLESS_ORDER.size())
	if grow > 1.0 and not clone:   # sonsuz: boss'lar her turda büyür
		e.resize(e.radius * grow)
	if e.brain:
		e.brain.is_clone = clone
		e.brain.apply_mutations(muts, name_key)
	bosses.append(e)
	var dps := BossBalance.player_dps(Game.get_player())
	print("[Vlys] Boss doğdu: %s | dalga: %d | can: %d | oyuncu dps: %.0f (tipik %.0f, çarpan %.2f)" % [data.id, wave, e.max_hp, dps, config.typical_player_dps(wave), config.boss_player_factor(wave, dps)])
	Events.boss_spawned.emit(e)
	return e


# ---------------- Ayrışma (üst üste binmeyi önler) ----------------

## Performans (geç dalga 250 zombi): eskiden kare başına ~25 ms'ydi (sözlük ızgara + sınırsız komşu).
## Şimdi: düz diziler + tamsayı anahtarlı ızgara, zombi başına en fazla SEP_MAX_NEIGHBORS komşu ve her karede
## zombilerin yarısı güncellenir (diğer yarı önceki itişini korur; 30 Hz ayrışma gözle fark edilmez).
const SEP_MAX_NEIGHBORS := 10
var _sep_parity := 0

## Mermi isabeti için paylaşılan ızgara (Performans 3): zombiler artık fizik motorunda çarpışma şekli taşımıyor
## (250 Area2D'nin her karede taşınması fizik süresinin ~%25'iydi). Mermiler bu ızgaradan en yakın hücrelere bakar.
static var hit_grid: Dictionary = {}       ## hücre anahtarı -> hit_list indeksleri
static var hit_list: Array[Enemy] = []      ## ızgaranın kurulduğu andaki Enemy.active kopyası
static var hit_big: Array[Enemy] = []       ## ızgara hücresine sığmayan dev boss'lar (yarıçap > HIT_BIG_RADIUS)
const HIT_BIG_RADIUS := 80.0


static func cell_key(p: Vector2) -> int:
	var inv := 1.0 / SEPARATION_CELL
	return (floori(p.x * inv) + 4096) * 8192 + (floori(p.y * inv) + 4096)


## p noktasına r (+ düşman yarıçapı) mesafede canlı düşmanlar; out'a ekler (mermi isabeti)
static func enemies_near(p: Vector2, r: float, out: Array[Enemy]) -> void:
	var inv := 1.0 / SEPARATION_CELL
	var cx := floori(p.x * inv) + 4096
	var cy := floori(p.y * inv) + 4096
	for dx in 3:
		for dy in 3:
			var cell: Variant = hit_grid.get((cx + dx - 1) * 8192 + cy + dy - 1)
			if cell == null:
				continue
			for j: int in cell:
				var e := hit_list[j]
				if is_instance_valid(e) and e.is_alive and e.radius <= HIT_BIG_RADIUS:
					var rr := r + e.radius
					if p.distance_squared_to(e.global_position) <= rr * rr:
						out.append(e)
	for e in hit_big:
		if is_instance_valid(e) and e.is_alive:
			var rr := r + e.radius
			if p.distance_squared_to(e.global_position) <= rr * rr:
				out.append(e)


func _physics_process(_delta: float) -> void:
	var list := Enemy.active
	var n := list.size()
	hit_list = list.duplicate()
	hit_big.clear()
	if n == 0:
		hit_grid = {}
		return
	var pos := PackedVector2Array()
	pos.resize(n)
	var rad := PackedFloat32Array()
	rad.resize(n)
	var mass := PackedFloat32Array()
	mass.resize(n)
	var grid := {}
	var inv := 1.0 / SEPARATION_CELL
	for i in n:
		var e: Enemy = list[i]
		var p := e.global_position
		pos[i] = p
		rad[i] = e.radius
		mass[i] = e.mass
		if e.radius > HIT_BIG_RADIUS:
			hit_big.append(e)
		var key := (floori(p.x * inv) + 4096) * 8192 + (floori(p.y * inv) + 4096)
		var cell: Variant = grid.get(key)
		if cell == null:
			grid[key] = [i]
		else:
			(cell as Array).append(i)
	hit_grid = grid
	_sep_parity = 1 - _sep_parity
	for i in range(_sep_parity if n > 60 else 0, n, 2 if n > 60 else 1):
		var p := pos[i]
		var ri := rad[i]
		var mi := mass[i]
		var push := Vector2.ZERO
		var cx := floori(p.x * inv) + 4096
		var cy := floori(p.y * inv) + 4096
		var seen := 0
		for dx in 3:
			for dy in 3:
				var cell: Variant = grid.get((cx + dx - 1) * 8192 + cy + dy - 1)
				if cell == null:
					continue
				for j: int in cell:
					if j == i:
						continue
					var d := p - pos[j]
					var min_d := (ri + rad[j]) * 0.9
					var dist2 := d.length_squared()
					if dist2 >= min_d * min_d:
						continue
					seen += 1
					if dist2 < 0.01:
						push += Vector2.from_angle(randf() * TAU)
					else:
						var dist := sqrt(dist2)
						push += d / dist * (min_d - dist) * (mass[j] / (mi + mass[j])) * 2.0
					if seen >= SEP_MAX_NEIGHBORS:
						break
				if seen >= SEP_MAX_NEIGHBORS:
					break
			if seen >= SEP_MAX_NEIGHBORS:
				break
		(list[i] as Enemy).separation = (push * SEPARATION_STRENGTH).limit_length(MAX_SEPARATION_SPEED)
