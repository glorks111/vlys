class_name EndlessCurse
extends RefCounted
## Sonsuz Mod lanetleri: 20. dalgadan sonra her 5 dalgada bir yenisi eklenir ve BİRİKİR
## (25: asit, 30: yenilenme, 35: sık atılma, 40: yeniden kalkma, 45: ölüm patlaması).
## WaveManager.start_wave -> setup(); Enemy (yenilenme/atılma) ve Game._on_enemy_killed (asit/kalkma/patlama) okur.

const ORDER: Array[StringName] = [&"acid", &"regen", &"lunge", &"revive", &"blast"]
const EVERY := 5

const ACID_CHANCE := 0.15
const ACID_RULES := {"acid_pool": {"duration": 3.0, "damage": 3.0, "radius": 50.0}}
const REGEN_PER_SEC := 0.015          ## en yüksek canın %1,5'i / sn (boss hariç)
const LUNGE_COOLDOWN_MULT := 0.55
const REVIVE_CHANCE := 0.10
const BLAST_CHANCE := 0.07

static var active: Array[StringName] = []
static var regen: float = 0.0
static var lunge_mult: float = 1.0
static var _revive: ReviveMod


## Dalga başında: etkin lanetleri hesaplar. Bu dalgada yeni eklenen laneti döndürür (yoksa &"")
static func setup(wave: int) -> StringName:
	var n := count_for(wave)
	active.clear()
	for i in n:
		active.append(ORDER[i])
	regen = REGEN_PER_SEC if has(&"regen") else 0.0
	lunge_mult = LUNGE_COOLDOWN_MULT if has(&"lunge") else 1.0
	if n > 0 and RunState.endless and (wave - RunState.get_config().total_waves) == n * EVERY:
		return ORDER[n - 1]
	return &""


static func count_for(wave: int) -> int:
	var total := RunState.get_config().total_waves
	if not RunState.endless or wave <= total:
		return 0
	return mini((wave - total) / EVERY, ORDER.size())


static func has(c: StringName) -> bool:
	return c in active


static func clear() -> void:
	active.clear()
	regen = 0.0
	lunge_mult = 1.0


## Normal zombi öldü (boss hariç)
static func enemy_died(enemy: Enemy, pos: Vector2) -> void:
	if active.is_empty() or enemy.is_boss():
		return
	if has(&"acid") and RunState.rng.randf() < ACID_CHANCE:
		AcidPool.spawn(pos, ACID_RULES)
	if has(&"revive"):
		if _revive == null:
			_revive = ReviveMod.new()
			_revive.chance = REVIVE_CHANCE
		_revive.enemy_died(enemy, pos)
	if has(&"blast") and not enemy.is_elite() and RunState.rng.randf() < BLAST_CHANCE:
		DeathBomb.spawn(pos, 70.0, 3.0, 0.6)


## HUD duyurusu: "SONSUZ LANET: ..." + tüm etkin lanetlerin listesi
static func title(c: StringName) -> String:
	return TranslationServer.translate("CURSE_" + String(c).to_upper())
