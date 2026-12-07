class_name Adaptation
extends RefCounted
## Sonsuz Mod uyumu: zombiler oyuncunun build'ine karşı önlem alır ("tek doğru build" olmasın).
## Oyuncunun verdiği hasar kaynağa göre sayılır (yakın / uzak / taret / durum = yanma, zehir...).
## Sonsuzda her dalga başında son dalgaların payına bakılır (eski dalgalar yarı yarıya söner):
## bir kaynak %60'ı geçerse zombiler o kaynağa dirençli olur ve karşı türler çoğalır.
## Dengeli (karışık) build'e direnç yok: çeşitlilik ödüllendirilir.
## Enemy.take_hit -> mult() / record(); WaveManager.start_wave -> setup() ve rules().

const SOURCES: Array[StringName] = [&"melee", &"ranged", &"turret", &"status"]
const DOMINANT_SHARE := 0.6
const RESIST_BASE := 0.15          ## ilk uyum: o kaynaktan gelen hasar -%15
const RESIST_PER_WAVE := 0.015     ## sonsuzdaki her dalga +%1,5
const RESIST_MAX := 0.45
## Karşı türler: kaynak -> {tür: ağırlık çarpanı}
const COUNTER_WEIGHTS := {
	&"melee": {"bloater": 2.0, "spitter": 1.8, "fatty": 1.5},     # yakına gelene patlayan / uzaktan tüküren
	&"ranged": {"runner": 1.6, "dog": 2.0, "riot": 2.0},         # hızlı ve kalkanlı
	&"turret": {"digger": 2.0, "dog": 1.8, "ghost": 1.6},        # taretin arkasından çıkan, hızlı, içinden geçen
	&"status": {"armored": 1.8, "brute": 1.6, "leech": 1.5},     # zırhlı, iri
}

static var counter: StringName = &""   ## şu an karşı önlem alınan kaynak (&"" = yok)
static var resist: float = 0.0
static var _dmg: Dictionary = {}


static func clear() -> void:
	counter = &""
	resist = 0.0
	_dmg = {}


## Oyuncunun verdiği hasar (Enemy.take_hit). Kaynak boşsa durum hasarı sayılır.
static func record(source: StringName, amount: float) -> void:
	if source == &"barrel":   # harita varili oyuncunun build'i değil
		return
	var k: StringName = source if source in SOURCES else &"status"
	_dmg[k] = float(_dmg.get(k, 0.0)) + amount


## Zombiye giden hasar çarpanı
static func mult(source: StringName) -> float:
	if counter == &"" or resist <= 0.0 or source == &"barrel":
		return 1.0
	var k: StringName = source if source in SOURCES else &"status"
	return 1.0 - resist if k == counter else 1.0


static func share(source: StringName) -> float:
	var total := 0.0
	for k in _dmg:
		total += float(_dmg[k])
	return float(_dmg.get(source, 0.0)) / total if total > 0.0 else 0.0


## Dalga başı. Dönen: bu dalgada uyum değiştiyse yeni kaynak (duyuru için), değilse &""
static func setup(wave: int) -> StringName:
	var cfg := RunState.get_config()
	var prev := counter
	if not RunState.endless or wave <= cfg.total_waves:
		counter = &""
		resist = 0.0
		_decay()
		return &""
	var best: StringName = &""
	var best_share := 0.0
	for k: StringName in SOURCES:
		var s := share(k)
		if s > best_share:
			best_share = s
			best = k
	counter = best if best_share >= DOMINANT_SHARE else &""
	resist = minf(RESIST_BASE + RESIST_PER_WAVE * float(wave - cfg.total_waves - 1), RESIST_MAX) if counter != &"" else 0.0
	print("[Vlys] Uyum: dalga %d | pay yakın %.0f%% uzak %.0f%% taret %.0f%% durum %.0f%% | karşı önlem: %s (-%.0f%%)" % [
		wave, share(&"melee") * 100.0, share(&"ranged") * 100.0, share(&"turret") * 100.0, share(&"status") * 100.0,
		String(counter) if counter != &"" else "yok", resist * 100.0])
	_decay()
	return counter if counter != prev else &""


static func _decay() -> void:
	for k in _dmg:
		_dmg[k] = float(_dmg[k]) * 0.5


## Doğma kuralları: karşı türlerin ağırlığı
static func apply_rules(r: Dictionary) -> void:
	if counter == &"":
		return
	var w: Dictionary = COUNTER_WEIGHTS.get(counter, {})
	for id: String in w:
		r["weight_" + id] = float(r.get("weight_" + id, 1.0)) * float(w[id])


static func title(c: StringName) -> String:
	return TranslationServer.translate("ADAPT_" + String(c).to_upper())
