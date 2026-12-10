class_name Products
extends RefCounted
## Gerçek parayla satılan ürünler (Google Play, hepsi "inapp" türü). Play Console'da AYNI kimliklerle açılmalı:
##   remove_ads    tek seferlik (tüketilmez)  Reklamları Kaldır + bir kez 300 elmas + rozet
##   starter_pack  tek seferlik (tüketilmez)  600 elmas + "Kıyamet Kuryesi" kıyafeti + 2 Canlanma Kiti
##   season_pass   tüketilir (her sezon yeniden alınır) Sezon Bileti premium hattı (o ay)
##   gems_200 / gems_550 / gems_1200 / gems_3000  tüketilir  elmas paketleri
## Fiyatlar Play Console'dan gelir (ülkeye göre). Ödül verme tek yer: grant(). Aynı satın alma jetonu iki kez
## ödüllendirilmez (meta["iap_tokens"]).

const REMOVE_ADS := "remove_ads"
const STARTER := "starter_pack"
const PASS := "season_pass"
const GEMS := {"gems_200": 200, "gems_550": 550, "gems_1200": 1200, "gems_3000": 3000}
const GEM_BONUS := {"gems_200": 0, "gems_550": 10, "gems_1200": 20, "gems_3000": 50}   ## % ekstra (etikette)
const STARTER_GEMS := 600
const STARTER_SKIN := "doomsday_courier"
const STARTER_KITS := 2
const NO_ADS_GEMS := 300
## Başlangıç Paketi teklifi: en az bu kadar run oynandıktan sonra ana menüde süreli görünür
const STARTER_AFTER_RUNS := 2
const STARTER_OFFER_HOURS := 48


static func all_ids() -> PackedStringArray:
	var out := PackedStringArray([REMOVE_ADS, STARTER, PASS])
	for id: String in GEMS:
		out.append(id)
	return out


static func is_consumable(id: String) -> bool:
	return id == PASS or GEMS.has(id)


static func owns_starter() -> bool:
	return bool(SaveManager.meta.get("starter_bought", false))


## Satın alınan ürünün ödülünü verir. token: Play satın alma jetonu ("" = test)
static func grant(id: String, token: String = "") -> void:
	if token != "":
		var seen: Array = SaveManager.meta.get("iap_tokens", [])
		if token in seen:
			return
		seen.append(token)
		if seen.size() > 100:
			seen = seen.slice(-100)
		SaveManager.meta["iap_tokens"] = seen
	match id:
		REMOVE_ADS:
			SaveManager.meta["ad_free"] = true
			if not bool(SaveManager.meta.get("no_ads_bonus", false)):
				SaveManager.meta["no_ads_bonus"] = true
				SaveManager.add_gems(NO_ADS_GEMS)
		STARTER:
			if not owns_starter():
				SaveManager.meta["starter_bought"] = true
				SaveManager.add_gems(STARTER_GEMS)
				Cosmetics.grant(STARTER_SKIN)
				var b: Dictionary = SaveManager.meta.get("boosts", {})
				b["revive_kit"] = int(b.get("revive_kit", 0)) + STARTER_KITS
				SaveManager.meta["boosts"] = b
		PASS:
			SeasonPass.set_premium()
		_:
			if GEMS.has(id):
				SaveManager.add_gems(int(GEMS[id]))
	SaveManager.save_meta()
	print("[Vlys] Satın alma ödülü verildi: %s" % id)


## Başlangıç Paketi teklifinin kalan süresi (sn); 0 = gösterilmez
static func starter_offer_left() -> int:
	if owns_starter():
		return 0
	if GameArgs.has("--starter-offer"):
		return STARTER_OFFER_HOURS * 3600 - 1
	var runs := int(SaveManager.meta.get("stats", {}).get("runs", 0))
	if runs < STARTER_AFTER_RUNS:
		return 0
	var now := int(Time.get_unix_time_from_system())
	var t0 := int(SaveManager.meta.get("starter_offer_t", 0))
	if t0 == 0:
		SaveManager.meta["starter_offer_t"] = now
		SaveManager.save_meta()
		t0 = now
	return maxi(t0 + STARTER_OFFER_HOURS * 3600 - now, 0)
