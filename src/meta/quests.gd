class_name Quests
extends RefCounted
## Günlük görevler: her gün 3 görev (tarihe göre sabit tohum), tamamlanınca elmas.
## Oyuncuyu rahat build'inin dışına iter: belirli karakter, yakın/uzak öldürme, boss, kombo, haftalık...
## Kayıt: SaveManager.meta["daily_quests"] = {"date": "2026-12-08", "quests": [{type, param, target, progress, reward, done}]}
## İlerleme: QuestTracker (oyun sahnesinde, Events sinyalleri) -> add().

## type -> [hedef seçenekleri, ödül]
const TEMPLATES := {
	"kills": [[300, 500, 800], 6],          ## bugün toplam zombi öldür
	"melee_kills": [[150, 250], 8],         ## yakın dövüşle öldür
	"ranged_kills": [[200, 350], 8],        ## ateşli/uzak silahla öldür
	"elite_kills": [[3, 6], 8],             ## elit zombi öldür
	"boss_kills": [[1, 2], 10],             ## boss kes
	"combo": [[40, 70], 7],                 ## tek seferde kombo
	"char_wave": [[8, 12], 12],             ## param karakteriyle X. dalgaya ulaş
	"danger_wave": [[6, 10], 12],           ## Tehlike 3+ ile X. dalgaya ulaş
	"weekly_wave": [[5, 10], 10],           ## haftalık meydan okumada X. dalgaya ulaş
	"endless_wave": [[22, 25], 15],         ## sonsuz modda X. dalgaya ulaş
}


static func today() -> String:
	return Time.get_date_string_from_system()


static func _data() -> Dictionary:
	if not SaveManager.meta.has("daily_quests") or not SaveManager.meta["daily_quests"] is Dictionary:
		SaveManager.meta["daily_quests"] = {"date": "", "quests": []}
	return SaveManager.meta["daily_quests"]


## Bugünün görevleri (gün değiştiyse yenileri üretilir)
static func current() -> Array:
	var d := _data()
	var t := today()
	if String(d.get("date", "")) != t or (d.get("quests", []) as Array).is_empty():
		d["date"] = t
		d["quests"] = _generate(t)
		SaveManager.save_meta()
	return d["quests"]


static func _generate(date: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vlys-quests-" + date)
	var types: Array = TEMPLATES.keys()
	types.sort()
	# sonsuz görevi yalnızca 20. dalgayı geçmiş oyuncuya
	if int((SaveManager.meta.get("stats", {}) as Dictionary).get("best_wave", 0)) < 21:
		types.erase("endless_wave")
	var out := []
	while out.size() < 3 and not types.is_empty():
		var ty: String = types[rng.randi() % types.size()]
		types.erase(ty)
		if ty == "melee_kills":
			types.erase("ranged_kills")   # ikisi aynı gün gelmesin
		elif ty == "ranged_kills":
			types.erase("melee_kills")
		var tpl: Array = TEMPLATES[ty]
		var targets: Array = tpl[0]
		var q := {"type": ty, "param": "", "target": int(targets[rng.randi() % targets.size()]),
			"progress": 0, "reward": int(tpl[1]), "done": false}
		if ty == "char_wave":
			var chars := []
			for id: String in CharacterDB.IDS:
				if CharacterDB.is_unlocked(CharacterDB.get_character(id)):
					chars.append(id)
			q["param"] = chars[rng.randi() % chars.size()] if not chars.is_empty() else "butcher"
		out.append(q)
	return out


## İlerleme ekle. mode "add": sayaca ekle, "max": en iyi değeri tut. Tamamlanınca elmas + bildirim.
static func add(ty: String, amount: int, mode: String = "add", param: String = "") -> void:
	for q: Dictionary in current():
		if q["done"] or String(q["type"]) != ty:
			continue
		if String(q.get("param", "")) != "" and String(q["param"]) != param:
			continue
		var before := int(q["progress"])
		q["progress"] = before + amount if mode == "add" else maxi(before, amount)
		if int(q["progress"]) >= int(q["target"]):
			q["progress"] = int(q["target"])
			q["done"] = true
			SaveManager.add_gems(int(q["reward"]))
			print("[Vlys] Günlük görev tamamlandı: %s | +%d elmas" % [text(q), int(q["reward"])])
			Achievements.toast(TranslationServer.translate("QUEST_DONE"), "%s  ·  %s" % [text(q), TranslationServer.translate("QUEST_REWARD").format({"n": int(q["reward"])})])
			Sfx.play(&"buy")


static func text(q: Dictionary) -> String:
	var ty := String(q["type"])
	var s := TranslationServer.translate("QUEST_" + ty.to_upper())
	var pname := ""
	if ty == "char_wave" and String(q["param"]) in CharacterDB.IDS:
		pname = TranslationServer.translate(CharacterDB.get_character(String(q["param"])).name_key)
	return s.format({"n": int(q["target"]), "char": pname})


static func done_count() -> int:
	var n := 0
	for q: Dictionary in current():
		if q["done"]:
			n += 1
	return n
