class_name Leaderboard
extends RefCounted
## Sıralama (Megabonk tarzı): her run öldüğünde skoruyla listeye girer. 20. dalgadan sonra oyun durmaz
## (Sonsuz Mod), oyuncu ne kadar uzun hayatta kalırsa o kadar yükselir.
## Skor = (ulaşılan dalga × 1000 + öldürme + boss × 2500 + 20 sonrası her dalga × 2000) × tehlike çarpanı
## Tehlike çarpanı = 1 + 0,25 × (tehlike - 1). Yerel liste SaveManager.meta["leaderboard"] (en iyi 100).
## Dünya sıralaması OnlineBoard'dan gelir (yapılandırılmışsa).

const MAX_ENTRIES := 100
const DEFAULT_NAME_KEY := "RANK_DEFAULT_NAME"


static func danger_mult(danger: int) -> float:
	return 1.0 + 0.25 * float(maxi(danger, 1) - 1)


static func compute_score(wave: int, kills: int, bosses: int, danger: int, total_waves: int = 20) -> int:
	var base := wave * 1000 + kills + bosses * 2500 + maxi(wave - total_waves, 0) * 2000
	return roundi(float(base) * danger_mult(danger))


static func entries() -> Array:
	var arr: Array = SaveManager.meta.get("leaderboard", [])
	return arr


## Oyuncu adı (sıralamada görünür). İlk açılışta "Hayatta Kalan #1234".
static func player_name() -> String:
	var n := String(SaveManager.meta.get("player_name", ""))
	if n.strip_edges() == "":
		n = TranslationServer.translate(DEFAULT_NAME_KEY).format({"n": randi_range(1000, 9999)})
		SaveManager.meta["player_name"] = n
		SaveManager.save_meta()
	return n


static func set_player_name(n: String) -> void:
	n = n.strip_edges().left(18)
	if n == "":
		return
	SaveManager.meta["player_name"] = n
	SaveManager.save_meta()


## Run sonu: girdiyi ekler, sıralar, kesip kaydeder. Dönen: {rank (1'den), total, score, best (rekor mu)}
static func submit(character: String, danger: int, wave: int, kills: int, bosses: int, daily: bool, week: String = "") -> Dictionary:
	var score := compute_score(wave, kills, bosses, danger)
	var arr := entries()
	var prev_best := int(arr[0]["score"]) if not arr.is_empty() else -1
	var e := {
		"name": player_name(), "char": character, "danger": danger, "wave": wave, "kills": kills,
		"bosses": bosses, "score": score, "time": int(Time.get_unix_time_from_system()), "daily": daily, "week": week,
	}
	if week != "":   # haftalık run: genel sıralamaya değil haftalık tabloya
		var best := Weekly.record(week, e)
		print("[Vlys] Haftalık skor: %d | hafta %s | dalga %d%s" % [score, week, wave, " | YENİ HAFTALIK REKOR" if best else ""])
		OnlineBoard.submit(e)
		return {"rank": 0, "total": 0, "score": score, "best": best, "entry": e, "weekly": true}
	arr.append(e)
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	var rank := arr.find(e) + 1
	if arr.size() > MAX_ENTRIES:
		arr.resize(MAX_ENTRIES)
	SaveManager.meta["leaderboard"] = arr
	SaveManager.meta["last_rank_time"] = e["time"]
	SaveManager.save_meta()
	print("[Vlys] Sıralama: skor %d | sıra #%d / %d | dalga %d | öldürme %d | boss %d | tehlike %d" % [score, rank, arr.size(), wave, kills, bosses, danger])
	OnlineBoard.submit(e)
	return {"rank": rank, "total": arr.size(), "score": score, "best": score > prev_best, "entry": e}


## Karakter (boşsa tümü) için sıralı liste
static func filtered(character: String = "") -> Array:
	if character == "":
		return entries()
	return entries().filter(func(e: Dictionary) -> bool: return String(e.get("char", "")) == character)
