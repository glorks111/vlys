class_name OnlineBoard
extends RefCounted
## Dünya sıralaması (isteğe bağlı): Supabase REST tablosu "scores". Ayar: res://data/online/leaderboard.cfg
##   [supabase] url="https://xxxx.supabase.co"  key="<anon public key>"
## Ayar yoksa/boşsa kapalıdır (oyun yalnızca yerel sıralamayı gösterir). Kurulum: docs/SIRALAMA.md
## Web (fetch) ve Android'de HTTPRequest ile çalışır. Gönderilemeyen skorlar kuyrukta bekler, sonra yeniden denenir.

const CFG_PATH := "res://data/online/leaderboard.cfg"
const TABLE := "scores"

static var _url: String = ""
static var _key: String = ""
static var _loaded: bool = false
static var last_code: int = 0   ## son okumanın HTTP kodu (400 = tabloda sütun yok, ör. "country")

## Ülke seçimi için kısa liste (kod -> [İngilizce, Türkçe]). Otomatik: cihaz dili/bölgesi.
const COUNTRIES := {
	"TR": ["Türkiye", "Türkiye"], "AZ": ["Azerbaijan", "Azerbaycan"], "DE": ["Germany", "Almanya"],
	"NL": ["Netherlands", "Hollanda"], "FR": ["France", "Fransa"], "GB": ["United Kingdom", "Birleşik Krallık"],
	"US": ["United States", "ABD"], "CA": ["Canada", "Kanada"], "BR": ["Brazil", "Brezilya"], "MX": ["Mexico", "Meksika"],
	"ES": ["Spain", "İspanya"], "IT": ["Italy", "İtalya"], "PT": ["Portugal", "Portekiz"], "RU": ["Russia", "Rusya"],
	"UA": ["Ukraine", "Ukrayna"], "PL": ["Poland", "Polonya"], "RO": ["Romania", "Romanya"], "BG": ["Bulgaria", "Bulgaristan"],
	"GR": ["Greece", "Yunanistan"], "SA": ["Saudi Arabia", "Suudi Arabistan"], "AE": ["UAE", "BAE"], "EG": ["Egypt", "Mısır"],
	"IN": ["India", "Hindistan"], "ID": ["Indonesia", "Endonezya"], "PH": ["Philippines", "Filipinler"],
	"JP": ["Japan", "Japonya"], "KR": ["South Korea", "Güney Kore"], "CN": ["China", "Çin"], "AU": ["Australia", "Avustralya"],
	"KZ": ["Kazakhstan", "Kazakistan"],
}
## Bölgesi olmayan dil kodları için tahmin
const LANG_COUNTRY := {"tr": "TR", "az": "AZ", "de": "DE", "nl": "NL", "fr": "FR", "es": "ES", "it": "IT", "pt": "BR",
	"ru": "RU", "uk": "UA", "pl": "PL", "ro": "RO", "bg": "BG", "el": "GR", "ar": "SA", "hi": "IN", "id": "ID",
	"ja": "JP", "ko": "KR", "zh": "CN", "kk": "KZ"}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(CFG_PATH) != OK:
		return
	_url = String(cf.get_value("supabase", "url", "")).strip_edges().trim_suffix("/")
	_key = String(cf.get_value("supabase", "key", "")).strip_edges()


static func enabled() -> bool:
	_load()
	return _url != "" and _key != ""


static func _headers() -> PackedStringArray:
	var h := PackedStringArray(["apikey: " + _key, "Content-Type: application/json", "Prefer: return=minimal"])
	if _key.begins_with("eyJ"):   # eski JWT anon anahtarı; yeni sb_publishable_ anahtarı yalnız apikey başlığıyla gider
		h.append("Authorization: Bearer " + _key)
	return h


static func _http() -> HTTPRequest:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var h := HTTPRequest.new()
	h.timeout = 10.0
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(h)
	return h


## Oyuncunun ülkesi (2 harf, ör. "TR"): elle seçildiyse o, yoksa cihazın bölgesi/dili. Bilinmiyorsa "".
static func country_code() -> String:
	var manual := String(SaveManager.meta.get("country", ""))
	if manual != "":
		return manual
	var loc := OS.get_locale().replace("-", "_")
	var parts := loc.split("_")
	for i in range(1, parts.size()):
		var p := parts[i].to_upper()
		if p.length() == 2 and p == parts[i] and p.is_valid_identifier():
			return p
	return String(LANG_COUNTRY.get(parts[0].to_lower(), ""))


static func set_country(code: String) -> void:
	SaveManager.meta["country"] = code
	SaveManager.save_meta()


static func country_name(code: String) -> String:
	if not COUNTRIES.has(code):
		return code
	var tr_lang := TranslationServer.get_locale().begins_with("tr")
	return String(COUNTRIES[code][1 if tr_lang else 0])


## Skoru gönderir; başarısız olursa kuyruğa koyar (bir sonraki gönderimde/listede yeniden denenir)
static func submit(entry: Dictionary) -> void:
	if not enabled():
		return
	# test/hile argümanlı (--god, --test-wave, ?play&test-wave ...) ve headless (CI) run'lar dünyaya gitmez
	if not GameArgs.user().is_empty() or DisplayServer.get_name() == "headless":
		print("[Vlys] Dünya sıralaması: test run'ı gönderilmedi")
		return
	var pending: Array = SaveManager.meta.get("online_pending", [])
	pending.append(_row(entry))
	SaveManager.meta["online_pending"] = pending
	SaveManager.save_meta()
	flush()


## then (isteğe bağlı): gönderim bitince (başarılı/başarısız) çağrılır; liste ekranı önce bekleyen skoru yollar, sonra çeker.
## Satırlar tek tek gönderilir: biri reddedilse (ör. tabloda "week" sütunu yoksa haftalık satır) diğerleri takılmaz.
static func flush(then: Callable = Callable()) -> void:
	if not enabled():
		return
	var pending: Array = SaveManager.meta.get("online_pending", [])
	_send_next(pending.duplicate(), then)


static func _send_next(queue: Array, then: Callable) -> void:
	if queue.is_empty():
		if then.is_valid():
			then.call()
		return
	var h := _http()
	if h == null:
		if then.is_valid():
			then.call()
		return
	var row: Dictionary = queue.pop_front()
	h.request_completed.connect(func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
		h.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
			var now: Array = SaveManager.meta.get("online_pending", [])
			now.erase(row)
			SaveManager.meta["online_pending"] = now
			SaveManager.save_meta()
			print("[Vlys] Dünya sıralamasına gönderildi: %s dalga %d" % [String(row.get("name", "")), int(row.get("wave", 0))])
		elif result == HTTPRequest.RESULT_SUCCESS and code == 400 and row.has("country"):
			# tabloda "country" sütunu henüz yok (docs/SIRALAMA.md): skor ülkesiz gönderilsin, kaybolmasın
			var now2: Array = SaveManager.meta.get("online_pending", [])
			var i := now2.find(row)
			var plain := row.duplicate()
			plain.erase("country")
			if i >= 0:
				now2[i] = plain
			SaveManager.meta["online_pending"] = now2
			queue.push_front(plain)
			print("[Vlys] Dünya sıralaması: country sütunu yok, ülkesiz gönderiliyor")
		else:
			print("[Vlys] Dünya sıralaması gönderilemedi (sonra denenecek) | sonuç %d kod %d | %s" % [result, code, body.get_string_from_utf8().left(200)])
		_send_next(queue, then))
	h.request("%s/rest/v1/%s" % [_url, TABLE], _headers(), HTTPClient.METHOD_POST, JSON.stringify([row]))


## Dünya listesini çeker: done.call(ok: bool, rows: Array). week "" = genel sıralama, "W2918" = o haftanın tablosu.
## extra: ek PostgREST süzgeci (sezon: Season.filter(), ülke: "country=eq.TR")
static func fetch(character: String, done: Callable, week: String = "", extra: String = "") -> void:
	last_code = 0
	if not enabled():
		done.call(false, [])
		return
	flush(func() -> void: _fetch_now(character, done, week, true, extra))


static func _fetch_now(character: String, done: Callable, week: String, filter_week: bool, extra: String = "") -> void:
	var h := _http()
	if h == null:
		done.call(false, [])
		return
	var q := "%s/rest/v1/%s?select=name,char:hero,danger,wave,kills,bosses,score,time&order=score.desc&limit=100" % [_url, TABLE]
	if character != "":
		q += "&hero=eq." + character.uri_encode()
	if week != "":
		q += "&week=eq." + week.uri_encode()
	elif filter_week:
		q += "&week=is.null"   # haftalık run'lar genel tabloda görünmez
	if extra != "":
		q += "&" + extra
	h.request_completed.connect(func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
		h.queue_free()
		last_code = code
		if result == HTTPRequest.RESULT_SUCCESS and code == 400 and week == "" and filter_week and not extra.begins_with("country"):
			_fetch_now(character, done, week, false, extra)   # tabloda "week" sütunu henüz yok: filtresiz dene
			return
		if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			if week != "":
				print("[Vlys] Haftalık dünya tablosu okunamadı | kod %d | %s" % [code, body.get_string_from_utf8().left(160)])
			done.call(false, [])
			return
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		done.call(data is Array, data if data is Array else []))
	h.request(q, _headers(), HTTPClient.METHOD_GET)


## Bir skorun dünya sırası: done.call(sıra, toplam) — sıra = (süzgeçteki daha yüksek skor sayısı) + 1.
## Hata olursa (0, 0). Haftalık satırlar sayılmaz.
static func rank_of(score: int, extra: String, done: Callable) -> void:
	if not enabled():
		done.call(0, 0)
		return
	_count(extra + "&score=gt.%d" % score, true, func(higher: int) -> void:
		if higher < 0:
			done.call(0, 0)
			return
		_count(extra, true, func(total: int) -> void:
			if total < 0:
				done.call(0, 0)
			else:
				done.call(higher + 1, maxi(total, higher + 1))))


static func _count(filters: String, filter_week: bool, done: Callable) -> void:
	var h := _http()
	if h == null:
		done.call(-1)
		return
	var q := "%s/rest/v1/%s?select=score&limit=1" % [_url, TABLE]
	if filter_week:
		q += "&week=is.null"
	if filters != "":
		q += "&" + filters.trim_prefix("&")
	var hd := _headers()
	hd.append("Prefer: count=exact")
	h.request_completed.connect(func(result: int, code: int, headers: PackedStringArray, _b: PackedByteArray) -> void:
		h.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 400 and filter_week and not filters.contains("country"):
			_count(filters, false, done)   # "week" sütunu yok
			return
		if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			done.call(-1)
			return
		for line in headers:   # Content-Range: 0-0/57  veya  */0
			if line.to_lower().begins_with("content-range:"):
				var tot := line.get_slice("/", 1).strip_edges()
				done.call(int(tot) if tot.is_valid_int() else -1)
				return
		done.call(-1))
	h.request(q, hd, HTTPClient.METHOD_GET)


static func _row(e: Dictionary) -> Dictionary:
	var r := {
		"name": String(e.get("name", "?")).left(18), "hero": String(e.get("char", "")),   # tablo sütunu: hero (okurken char:hero)
		"danger": int(e.get("danger", 1)), "wave": int(e.get("wave", 0)), "kills": int(e.get("kills", 0)),
		"bosses": int(e.get("bosses", 0)), "score": int(e.get("score", 0)), "time": int(e.get("time", 0)),
		"ver": String(ProjectSettings.get_setting("application/config/version", "")),
	}
	if String(e.get("week", "")) != "":
		r["week"] = String(e["week"])
	var cc := country_code()
	if cc != "":
		r["country"] = cc
	return r
