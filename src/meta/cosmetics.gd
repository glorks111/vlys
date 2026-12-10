class_name Cosmetics
extends RefCounted
## Kıyafetler (yalnızca görsel; güç vermez). İki tür:
##  - Karaktere özel: "<karakter>_alt" (Yedek Kıyafet, 150 elmas) ve "<karakter>_elite" (Elit Takım, 300 elmas, parıltı)
##  - Ortak (her karaktere giyilir): Sezon Bileti ödülleri ve Başlangıç Paketi kıyafeti; elmasla satılmaz
## Kayıt: meta["skins_owned"] (id listesi), meta["skin_equipped"] {karakter_id: kıyafet_id}. "" = varsayılan.
## Test: --all-skins (hepsi sahip sayılır)

const ALT_PRICE := 150
const ELITE_PRICE := 300

## Ortak kıyafetler. Anahtarlar AdventurerVisual renkleridir; olmayanlar karakterin kendi rengi kalır.
## src: "pass" (Sezon Bileti havuzu) / "starter" (Başlangıç Paketi)
const UNIVERSAL := {
	"winter_soldier": {"src": "pass", "jacket": Color("e8eef4"), "shirt": Color("9fb8c8"), "pants": Color("c8d2dc"),
		"boot": Color("5a6a78"), "accessory_color": Color("6fa8d8"), "aura": Color("bfe6ff")},
	"night_hunter": {"src": "pass", "jacket": Color("23262e"), "shirt": Color("3a3f4a"), "pants": Color("2a2d34"),
		"boot": Color("15161a"), "accessory_color": Color("7a3cff"), "aura": Color("8a5cff")},
	"blood_moon": {"src": "pass", "jacket": Color("7a1418"), "shirt": Color("1e1012"), "pants": Color("3a1416"),
		"boot": Color("1a0c0c"), "hair": Color("d8d0c8"), "accessory_color": Color("ff3a2a"), "aura": Color("ff2a1a")},
	"hazmat": {"src": "pass", "jacket": Color("f0d020"), "shirt": Color("383838"), "pants": Color("e0c018"),
		"boot": Color("2a2a2a"), "accessory_color": Color("2a2a2a"), "aura": Color("9aff3a")},
	"neon_runner": {"src": "pass", "jacket": Color("ff3aa8"), "shirt": Color("1a1a2a"), "pants": Color("2a2ad8"),
		"boot": Color("f0f0f0"), "hair": Color("3af0ff"), "accessory_color": Color("3af0ff"), "aura": Color("ff5ad8")},
	"desert_ranger": {"src": "pass", "jacket": Color("c8a46a"), "shirt": Color("efe0b8"), "pants": Color("8a7048"),
		"boot": Color("5a3e22"), "accessory_color": Color("d86a2a"), "aura": Color("ffc06a")},
	"toxic_punk": {"src": "pass", "jacket": Color("2a3a22"), "shirt": Color("b8ff3a"), "pants": Color("1e2a1a"),
		"boot": Color("101410"), "hair": Color("b8ff3a"), "accessory_color": Color("b8ff3a"), "aura": Color("7aff2a")},
	"golden_survivor": {"src": "pass", "jacket": Color("e8b830"), "shirt": Color("fff0b8"), "pants": Color("a87818"),
		"boot": Color("5a3e10"), "accessory_color": Color("fff0b8"), "aura": Color("ffd84a")},
	"doomsday_courier": {"src": "starter", "jacket": Color("d84a1a"), "shirt": Color("202020"), "pants": Color("303034"),
		"boot": Color("181818"), "accessory_color": Color("ffb030"), "aura": Color("ff7a2a")},
}

## Sezon Bileti kıyafet havuzu: her sezon (ay) sırayla 4 kıyafet (1 ücretsiz + 3 premium)
const PASS_POOL := ["winter_soldier", "night_hunter", "blood_moon", "golden_survivor",
	"desert_ranger", "hazmat", "neon_runner", "toxic_punk"]


static func char_skins(cid: String) -> Array:
	return [cid + "_alt", cid + "_elite"]


static func is_universal(id: String) -> bool:
	return UNIVERSAL.has(id)


## Kıyafetin bağlı olduğu karakter ("" = ortak)
static func owner_of(id: String) -> String:
	if id.ends_with("_alt"):
		return id.trim_suffix("_alt")
	if id.ends_with("_elite"):
		return id.trim_suffix("_elite")
	return ""


static func price(id: String) -> int:
	if id.ends_with("_alt"):
		return ALT_PRICE
	if id.ends_with("_elite"):
		return ELITE_PRICE
	return 0


static func display_name(id: String) -> String:
	if id == "":
		return TranslationServer.translate("SKIN_DEFAULT")
	if is_universal(id):
		return TranslationServer.translate("SKIN_" + id.to_upper())
	return TranslationServer.translate("SKIN_ELITE" if id.ends_with("_elite") else "SKIN_ALT")


static func owned_list() -> Array:
	return SaveManager.meta.get("skins_owned", [])


static func is_owned(id: String) -> bool:
	return id == "" or id in owned_list() or GameArgs.has("--all-skins")


## Kıyafeti verir (Bilet/Paket ödülü). Zaten varsa false.
static func grant(id: String) -> bool:
	var arr := owned_list()
	if id in arr:
		return false
	arr.append(id)
	SaveManager.meta["skins_owned"] = arr
	SaveManager.save_meta()
	print("[Vlys] Kıyafet kazanıldı: %s" % id)
	return true


static func buy(id: String) -> bool:
	var p := price(id)
	if p <= 0 or is_owned(id) or not SaveManager.spend_gems(p):
		return false
	grant(id)
	return true


static func equipped(cid: String) -> String:
	var forced := GameArgs.value("--skin")   # CI: --skin=elite / alt / <ortak_id>
	if forced != "":
		return cid + "_" + forced if forced in ["alt", "elite"] else forced
	var id := String(SaveManager.meta.get("skin_equipped", {}).get(cid, ""))
	return id if is_owned(id) else ""


static func equip(cid: String, id: String) -> void:
	if not is_owned(id):
		return
	var d: Dictionary = SaveManager.meta.get("skin_equipped", {})
	d[cid] = id
	SaveManager.meta["skin_equipped"] = d
	SaveManager.save_meta()


static func _rot(c: Color, dh: float, min_s: float, min_v: float) -> Color:
	return Color.from_hsv(fposmod(c.h + dh, 1.0), maxf(c.s, min_s), maxf(c.v, min_v))


## Kıyafetin renkleri (AdventurerVisual alan adları). Boş sözlük = varsayılan görünüm.
static func colors(id: String, c: CharacterData) -> Dictionary:
	if id == "" or c == null:
		return {}
	if is_universal(id):
		return UNIVERSAL[id]
	if id.ends_with("_alt"):   # Yedek Kıyafet: renk tonları çevrilmiş takım
		return {"jacket": _rot(c.jacket_color, 0.42, 0.45, 0.5), "pants": _rot(c.pants_color, 0.3, 0.25, 0.32),
			"shirt": c.shirt_color.lightened(0.15), "accessory_color": _rot(c.accessory_color, 0.42, 0.4, 0.5)}
	if id.ends_with("_elite"):   # Elit Takım: siyah takım + karakter rengi şerit ve parıltı
		return {"jacket": Color("1c1a22"), "shirt": c.color, "pants": Color("26232c"), "boot": Color("101014"),
			"accessory_color": c.color.lightened(0.2), "aura": c.color}
	return {}
