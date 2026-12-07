class_name BalanceProbe
extends Node
## Denge ölçümü (CI): godot res://src/game/game.tscn -- --balance=<mod> [--character=x] [--danger=n]
## Ölümsüzlük YOK. Modlar:
##   still / kite           : basit bot (rastgele yükseltme, açgözlü mağaza); sabit durur / daire çizer
##   still_smart / kite_smart: akıllı bot (insan gibi): yükseltmeyi değerine göre seçer ve beğenmezse yeniler,
##                            mağazada silah birleştirir, eşyayı stat değerine göre alır; kite_smart kalabalıktan kaçar
## Her dalga sonunda tek satır "[Denge]" yazar; ölünce/zaferde özet yazıp oyunu kapatır.

var mode := "still"
var _earned := 0
var _spent := 0
var _last_mat := 0
var _kills := 0
var _ttk_sum := 0.0
var _ttk_n := 0
var _taken := 0.0
var _boss_frame: Dictionary = {}   ## boss örnek kimliği -> doğduğu fizik karesi
var _boss_taken: float = 0.0
var _healed := 0.0
var _last_hp := -1.0
var _min_hp_ratio := 1.0
var _peak_alive := 0
var _total_earned := 0
var _player: Player
var smart := false
var _units: Dictionary = {}   ## stat -> 1. kademe yükseltme miktarı (değer birimi)

## Akıllı botun stat önemi (1 birim = o statın 1. kademe yükseltmesi)
const WEIGHTS := {&"damage_pct": 3.0, &"attack_speed_pct": 3.0, &"max_hp": 2.5, &"life_steal": 2.2, &"armor": 2.2,
	&"hp_regen": 2.0, &"crit_chance": 1.5, &"melee_damage": 1.5, &"ranged_damage": 1.5, &"dodge": 1.5,
	&"move_speed_pct": 1.0, &"attack_range": 0.8, &"luck": 0.6, &"pickup_range": 0.4}


func setup(p: Player, p_mode: String) -> void:
	_player = p
	mode = p_mode
	smart = mode.ends_with("_smart")
	var table := load(LevelUpScreen.TABLE_PATH) as UpgradeTable
	for u: UpgradeData in table.upgrades:
		_units[u.stat] = maxf(u.amount_for(0), 0.001)
	_player.bot_abilities = smart
	if mode.begins_with("kite"):
		_player.auto_move = not smart
		_player.bot_control = smart
	_last_mat = RunState.materials
	Events.materials_changed.connect(_on_materials)
	Events.enemy_killed.connect(_on_kill)
	Events.player_damaged.connect(func(a: float) -> void: _taken += a)
	Events.player_health_changed.connect(_on_hp)
	Events.wave_started.connect(func(_w: int, _d: float) -> void: _reset())
	Events.wave_finished.connect(_on_wave_finished)
	Events.player_died.connect(_on_died)
	Events.boss_spawned.connect(_on_boss_spawned)
	Events.enemy_killed.connect(_on_boss_killed)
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
		_player.damage_by_tag = {}


func _process(_delta: float) -> void:
	_peak_alive = maxi(_peak_alive, Enemy.active.size())


## kite_smart hareketi (insan gibi): zombi çok yakınsa kaç; değilse en yakın malzemeye yürü;
## menzilde zombi yoksa en yakın zombiye yaklaş; kenara sıkışma (merkeze dön)
func _physics_process(_delta: float) -> void:
	if _player == null or not _player.bot_control:
		return
	var p := _player.global_position
	var push := Vector2.ZERO
	# yakın dövüş silahı çoğunluktaysa zombilere daha çok yaklaş (bıçak menzili ~150)
	var melee := 0
	for w in RunState.weapons:
		if WeaponDB.is_melee_family(w["family"]):
			melee += 1
	var flee := 95.0 if melee * 2 > RunState.weapons.size() else 190.0
	var nearest_d := INF
	var nearest := Vector2.ZERO
	var is_melee := melee * 2 > RunState.weapons.size()
	for e in Enemy.active:
		if not e.is_alive:
			continue
		var d := e.global_position - p
		var l := d.length()
		if e.is_boss():   # boss: uyarı alanlarından kaçılır (aşağıda); yakın dövüşçü dibine girer, menzilli ~300 px'te durur
			var want := e.radius + (55.0 if is_melee else 300.0)
			push += d / maxf(l, 1.0) * clampf((l - want) / 120.0, -1.5, 1.0)
			continue
		if l < nearest_d:
			nearest_d = l
			nearest = e.global_position
		if l < flee and l > 0.1:
			push -= d / l * pow((flee - l) / flee, 0.7) * 2.2
	if nearest_d > flee * 0.8:   # tehlike yokken malzeme topla
		var gem_d := INF
		var gem := Vector2.ZERO
		for g in MaterialPickup.all:
			if is_instance_valid(g):
				var gd := p.distance_to(g.global_position)
				if gd < gem_d:
					gem_d = gd
					gem = g.global_position
		if gem_d < 900.0:
			push += (gem - p).normalized() * 1.2
		elif nearest_d > flee + 140.0 and nearest_d < INF:
			push += (nearest - p).normalized() * 0.7
	# Boss uyarı alanlarından kaç (insan oyuncu kırmızı alanı görüp çıkar)
	if WaveManager.instance:
		for b in WaveManager.instance.bosses:
			if not is_instance_valid(b) or not b.is_alive or b.brain == null:
				continue
			for t: Vector3 in b.brain.threats():
				var c := Vector2(t.x, t.y)
				var dd := p - c
				var l := dd.length()
				if l < t.z + 50.0:
					var away := dd / l if l > 1.0 else Vector2.from_angle(randf() * TAU)
					push += away * 4.0
	var arena := Game.get_arena()
	if arena:
		var to_c := arena.get_center() - p
		var half := arena.get_rect().size * 0.5
		var edge := maxf(absf(to_c.x) / half.x, absf(to_c.y) / half.y)
		push += to_c.normalized() * clampf((edge - 0.7) * 4.0, 0.0, 2.0)
	_player.bot_dir = push.limit_length(1.0) if push.length() > 0.1 else Vector2.ZERO


func score_stats(values: Dictionary) -> float:
	var sc := 0.0
	for k in values:
		var key := StringName(k)   # to_dict String anahtar verir
		sc += float(values[k]) / float(_units.get(key, 1.0)) * float(WEIGHTS.get(key, 0.3))
	return sc


## Akıllı seviye seçimi: 4 seçenekten en değerlisi; tatmin etmezse (makul fiyattaysa) yenile
func pick_level_ups(table: UpgradeTable) -> void:
	var n := 0
	var rerolls := 0
	while RunState.pending_level_ups + RunState.pending_wave_rewards > 0:
		var tries := 0
		var best: Dictionary = {}
		while true:
			var opts := table.roll_options(4, RunState.wave, _player.stats.luck, RunState.rng)
			var best_sc := -INF
			for o in opts:
				var sc := score_stats({o["stat"]: o["amount"]})
				if sc > best_sc:
					best_sc = sc
					best = o
			var cost := table.reroll_cost(RunState.wave, RunState.levelup_reroll_count)
			if best_sc >= 4.0 or tries >= 4 or cost > RunState.materials * 0.3 or not RunState.spend_materials(cost):
				break
			RunState.levelup_reroll_count += 1
			tries += 1
			rerolls += 1
		RunState.apply_upgrade(best["stat"], best["amount"])
		if RunState.pending_level_ups > 0:
			RunState.pending_level_ups -= 1
		else:
			RunState.pending_wave_rewards -= 1
		n += 1
	print("[Denge] seviye seçimi: %d seçim, %d yenileme" % [n, rerolls])


func _offer_score(o: Dictionary) -> float:
	if o["type"] == "weapon":
		var fam: String = o["family"]
		var tier := int(o["tier"])
		if not ShopLogic.can_take_weapon(fam, tier):
			return -1.0
		var same := false
		for w in RunState.weapons:
			if w["family"] == fam:
				same = true
		if not RunState.has_weapon_slot():
			return 8.0 + tier     # birleşip bir üst kademe
		return (6.0 if same else 5.0) + tier
	var item := ItemDB.get_item(str(o["id"]))
	if item == null or item.stats == null:
		return 1.0
	return score_stats(item.stats.to_dict())


## Akıllı mağaza: en değerli alınabilir teklifi al; kayda değer bir şey kalmayınca (paran yetiyorsa) yenile
func smart_shop(offers: Array) -> Array:
	var bought: PackedStringArray = []
	var rerolls := 0
	for _guard in 40:
		var best: Dictionary = {}
		var best_sc := 1.5
		for o in offers:
			if int(o["price"]) > RunState.materials:
				continue
			var sc := _offer_score(o)
			if sc > best_sc:
				best_sc = sc
				best = o
		if not best.is_empty() and ShopLogic.buy(best):
			offers.erase(best)
			bought.append(best.get("family", best.get("id", "?")))
			continue
		if rerolls < 4 and RunState.materials >= ShopLogic.reroll_cost() * 3:
			RunState.spend_materials(ShopLogic.reroll_cost())
			RunState.reroll_count += 1
			rerolls += 1
			offers = ShopLogic.refill([])
			continue
		break
	print("[Denge] mağaza: %s | yenileme %d | kasa %d" % [", ".join(bought), rerolls, RunState.materials])
	return offers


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


func _src() -> String:
	var parts: PackedStringArray = []
	for k in _player.damage_by_tag:
		parts.append("%s %.0f" % [k, _player.damage_by_tag[k]])
	return ", ".join(parts)


func _weapons() -> String:
	var parts: PackedStringArray = []
	for w in RunState.weapons:
		parts.append("%s%d%s" % [w["family"], int(w["tier"]), "*" if w.get("evo", false) else ""])
	return ",".join(parts)


func _on_boss_spawned(e: Node2D) -> void:
	_boss_frame[e.get_instance_id()] = Engine.get_physics_frames()
	_boss_taken = _taken


func _on_boss_killed(e: Node2D, _pos: Vector2) -> void:
	if not _boss_frame.has(e.get_instance_id()):
		return
	var secs := float(Engine.get_physics_frames() - int(_boss_frame[e.get_instance_id()])) / Engine.physics_ticks_per_second
	_boss_frame.erase(e.get_instance_id())
	print("[Denge] boss %s | süre %.1fs | can %d | boss savaşında alınan hasar %.0f | oyuncu dps %.0f" % [
		(e as Enemy).data.id, secs, (e as Enemy).max_hp, _taken - _boss_taken, BossBalance.player_dps(_player)])


func _on_wave_finished(w: int) -> void:
	# Oyun süresi --fixed-fps ile hızlandırılmış olabilir: süreyi dalga uzunluğundan değil, sayaçlardan okuruz
	var avg_ttk := _ttk_sum / maxf(_ttk_n, 1)
	print("[Denge] d%02d | kazanılan %4d harcanan %4d kasa %4d | öldürme %4d ttk %.1fs | sağ kalan %3d tepe %3d | temas %4d/%4d | hasar %5.0f iyileşme %5.0f min_can %3.0f%% | sv %d | dps %.0f | %s | %s" % [
		w, _earned, _spent, RunState.materials, _kills, avg_ttk, Enemy.active.size(), _peak_alive,
		_player.contact_hits, _player.contact_attempts, _taken, _healed, _min_hp_ratio * 100.0,
		RunState.level, BossBalance.player_dps(_player), _stats(), _weapons()])
	print("[Denge]      hasar kaynağı: %s | %s" % [_src(), WaveManager.instance.director.debug_text() if WaveManager.instance else ""])
	if RunState.is_final_wave():
		print("[Denge] SONUÇ | mod %s | zafer | toplam malzeme %d" % [mode, _total_earned])
		get_tree().quit()


func _on_died() -> void:
	print("[Denge] d%02d | ÖLDÜ | öldürme %d | sağ kalan %d | temas %d/%d | hasar %.0f iyileşme %.0f | sv %d | %s | %s" % [
		RunState.wave, _kills, Enemy.active.size(), _player.contact_hits, _player.contact_attempts, _taken, _healed,
		RunState.level, _stats(), _weapons()])
	print("[Denge]      hasar kaynağı: %s | %s" % [_src(), WaveManager.instance.director.debug_text() if WaveManager.instance else ""])
	print("[Denge] SONUÇ | mod %s | öldü dalga %d | toplam malzeme %d" % [mode, RunState.wave, _total_earned])
	get_tree().quit()
