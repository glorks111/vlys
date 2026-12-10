class_name SeasonPass
extends RefCounted
## SEZON BİLETİ: her sezon (takvim ayı, Season) 30 kademe. Run oynadıkça sezon puanı (SP) kazanılır.
## İki hat: ücretsiz (herkes) + premium (Play'den "season_pass" satın alınca o sezon için açılır).
## Kademe ödülleri elle alınır (Sezon Bileti ekranı). Sezon değişince puan ve ödüller sıfırlanır (alınmamışlar yanar).
## Kayıt: meta["pass"] = {season, xp, free: [kademe], prem: [kademe], premium: bool}
## Test: --pass-xp=N (puan ver), --pass-premium (premium aç)

const TIERS := 30
const XP_PER_TIER := 200
const RUN_XP_CAP := 600


static func data() -> Dictionary:
	var d: Dictionary = SaveManager.meta.get("pass", {})
	if String(d.get("season", "")) != Season.current():
		d = {"season": Season.current(), "xp": 0, "free": [], "prem": [], "premium": false}
		SaveManager.meta["pass"] = d
	return d


static func xp() -> int:
	return int(data().get("xp", 0))


## Tamamlanan kademe sayısı (0..30)
static func tier() -> int:
	return mini(xp() / XP_PER_TIER, TIERS)


static func is_premium() -> bool:
	return bool(data().get("premium", false))


static func set_premium() -> void:
	var d := data()
	d["premium"] = true
	SaveManager.save_meta()
	print("[Vlys] Sezon Bileti premium açıldı: %s" % Season.current())


static func add_xp(n: int) -> void:
	if n <= 0:
		return
	var d := data()
	var before := tier()
	d["xp"] = int(d.get("xp", 0)) + n
	SaveManager.save_meta()
	if tier() > before:
		print("[Vlys] Sezon Bileti kademe %d" % tier())


## Run sonu sezon puanı: dalga, boss, öldürme ve galibiyet; run başına en fazla RUN_XP_CAP
static func run_xp(wave: int, kills: int, bosses: int, victory: bool) -> int:
	return mini(wave * 10 + bosses * 40 + kills / 25 + (100 if victory else 0), RUN_XP_CAP)


## Bu sezonun bilet kıyafetleri: [ücretsiz, premium1, premium2, premium3]
static func season_skins() -> Array:
	var m := int(Season.current().right(2))
	var pool := Cosmetics.PASS_POOL
	var out: Array = []
	for k in 4:
		out.append(pool[(m * 4 + k) % pool.size()])
	return out


## Kademe ödülü {type: gems|boost|skin, n | id}. k = 1..30
static func reward(k: int, premium: bool) -> Dictionary:
	var sk := season_skins()
	if not premium:
		match k:
			5: return {"type": "boost", "id": "supply_crate"}
			10: return {"type": "boost", "id": "revive_kit"}
			15: return {"type": "skin", "id": sk[0]}
			20: return {"type": "boost", "id": "weapon_kit"}
			25: return {"type": "boost", "id": "revive_kit"}
			30: return {"type": "gems", "n": 100}
		return {"type": "gems", "n": 10}
	match k:
		1: return {"type": "gems", "n": 100}
		5: return {"type": "boost", "id": "weapon_kit"}
		8: return {"type": "skin", "id": sk[1]}
		12: return {"type": "boost", "id": "revive_kit"}
		18: return {"type": "skin", "id": sk[2]}
		22: return {"type": "boost", "id": "supply_crate"}
		26: return {"type": "boost", "id": "revive_kit"}
		30: return {"type": "skin", "id": sk[3]}
	return {"type": "gems", "n": 25}


static func is_claimed(k: int, premium: bool) -> bool:
	return k in Array(data().get("prem" if premium else "free", []))


static func can_claim(k: int, premium: bool) -> bool:
	return k <= tier() and not is_claimed(k, premium) and (not premium or is_premium())


## Ödülü verir. Sahip olunan kıyafet yerine 200 elmas verilir.
static func claim(k: int, premium: bool) -> bool:
	if not can_claim(k, premium):
		return false
	var r := reward(k, premium)
	match String(r["type"]):
		"gems":
			SaveManager.add_gems(int(r["n"]))
		"boost":
			var b: Dictionary = SaveManager.meta.get("boosts", {})
			b[r["id"]] = int(b.get(r["id"], 0)) + 1
			SaveManager.meta["boosts"] = b
		"skin":
			if not Cosmetics.grant(String(r["id"])):
				SaveManager.add_gems(200)
	var d := data()
	var arr: Array = d.get("prem" if premium else "free", [])
	arr.append(k)
	d["prem" if premium else "free"] = arr
	SaveManager.save_meta()
	return true


static func claimable_count() -> int:
	var n := 0
	for k in range(1, tier() + 1):
		if can_claim(k, false):
			n += 1
		if can_claim(k, true):
			n += 1
	return n


## Alınabilecek bütün ödülleri alır; alınan sayısı
static func claim_all() -> int:
	var n := 0
	for k in range(1, tier() + 1):
		for p: bool in [false, true]:
			if claim(k, p):
				n += 1
	return n


static func apply_test_args() -> void:
	var x := GameArgs.value("--pass-xp")
	if x != "" and xp() < int(x):
		data()["xp"] = int(x)
	if GameArgs.has("--pass-premium"):
		data()["premium"] = true
