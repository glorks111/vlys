class_name Season
extends RefCounted
## Sezonlu dünya sıralaması: her takvim ayı (UTC) bir sezondur ("2026-12"). Sezon tablosu o ay gönderilen
## genel (haftalık olmayan) skorlardır; Supabase'de ek sütun gerekmez (created_at ile süzülür).
## Ay bitince oyuncunun o sezondaki en iyi skorunun dünya sırası sorulur ve ödül verilir (bir kez):
##   #1: 500 elmas + altın rozet · ilk 3: 300 + rozet · ilk %10: 150 + rozet · ilk %25: 60 · katılım: 20
## Kayıt: meta["season_claimed"] (son ödüllendirilen sezon), meta["season_badges"] ([{season, rank, total, tier}]).
## Test: --season-reward=SIRA:TOPLAM (ağsız ödül penceresi).

const REWARDS := {"first": 500, "top3": 300, "top10": 150, "top25": 60, "joined": 20}
const BADGE_TIERS := ["first", "top3", "top10"]


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


static func id_at(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%04d-%02d" % [int(d["year"]), int(d["month"])]


static func current() -> String:
	return id_at(_now())


static func previous() -> String:
	var y := int(current().left(4))
	var m := int(current().right(2)) - 1
	if m < 1:
		m = 12
		y -= 1
	return "%04d-%02d" % [y, m]


static func _next(season: String) -> String:
	var y := int(season.left(4))
	var m := int(season.right(2)) + 1
	if m > 12:
		m = 1
		y += 1
	return "%04d-%02d" % [y, m]


## Sezonun başlangıç ve bitiş anı (unix, UTC): [başlangıç, bitiş)
static func bounds(season: String) -> Vector2i:
	var a := Time.get_unix_time_from_datetime_string(season + "-01T00:00:00")
	var b := Time.get_unix_time_from_datetime_string(_next(season) + "-01T00:00:00")
	return Vector2i(a, b)


## Supabase süzgeci: o ay gönderilen satırlar
static func filter(season: String) -> String:
	return "and=(created_at.gte.%s-01,created_at.lt.%s-01)" % [season, _next(season)]


static func days_left() -> int:
	return maxi(ceili(float(bounds(current()).y - _now()) / 86400.0), 0)


## "Aralık 2026"
static func display(season: String) -> String:
	return "%s %s" % [TranslationServer.translate("MONTH_%d" % int(season.right(2))), season.left(4)]


static func tier_for(rank: int, total: int) -> String:
	if rank <= 0 or total <= 0:
		return ""
	if rank == 1:
		return "first"
	if rank <= 3:
		return "top3"
	if rank <= maxi(ceili(total * 0.10), 1):
		return "top10"
	if rank <= maxi(ceili(total * 0.25), 1):
		return "top25"
	return "joined"


## Yerel listeden o sezondaki en iyi genel skor (haftalık run'lar hariç); yoksa -1
static func local_best(season: String) -> int:
	var b := bounds(season)
	var best := -1
	for e: Dictionary in Leaderboard.entries():
		var t := int(e.get("time", 0))
		if t >= b.x and t < b.y and String(e.get("week", "")) == "":
			best = maxi(best, int(e.get("score", 0)))
	return best


static func badges() -> Array:
	return SaveManager.meta.get("season_badges", [])


## Ödülü verir, kaydeder; pencere için özet döner
static func grant(season: String, rank: int, total: int) -> Dictionary:
	var tier := tier_for(rank, total)
	var gems := int(REWARDS.get(tier, 0))
	if gems > 0:
		SaveManager.add_gems(gems)
	if tier in BADGE_TIERS:
		var arr := badges().filter(func(b: Dictionary) -> bool: return String(b.get("season", "")) != season)
		arr.append({"season": season, "rank": rank, "total": total, "tier": tier})
		SaveManager.meta["season_badges"] = arr
	SaveManager.meta["season_claimed"] = season
	SaveManager.save_meta()
	print("[Vlys] Sezon ödülü: %s | sıra %d / %d | %s | +%d elmas" % [season, rank, total, tier, gems])
	return {"season": season, "rank": rank, "total": total, "tier": tier, "gems": gems, "badge": tier in BADGE_TIERS}


## Biten sezonun ödülünü bir kez kontrol eder; ödül varsa done.call(özet). Ağ yoksa sonra yeniden dener.
static func check_rewards(done: Callable) -> void:
	var forced := GameArgs.value("--season-reward")
	if forced != "":
		var p := forced.split(":")
		done.call(grant(previous(), int(p[0]), int(p[1]) if p.size() > 1 else 100))
		return
	var prev := previous()
	if String(SaveManager.meta.get("season_claimed", "")) == prev or not OnlineBoard.enabled():
		return
	if not GameArgs.user().is_empty() or DisplayServer.get_name() == "headless":
		return
	var best := local_best(prev)
	if best < 0:   # o sezon oynamadı: ödül yok, bir daha sorma
		SaveManager.meta["season_claimed"] = prev
		SaveManager.save_meta()
		return
	OnlineBoard.rank_of(best, filter(prev), func(rank: int, total: int) -> void:
		if rank > 0 and total > 0 and String(SaveManager.meta.get("season_claimed", "")) != prev:
			done.call(grant(prev, rank, total)))
