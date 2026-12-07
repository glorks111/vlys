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
		else:
			print("[Vlys] Dünya sıralaması gönderilemedi (sonra denenecek) | sonuç %d kod %d | %s" % [result, code, body.get_string_from_utf8().left(200)])
		_send_next(queue, then))
	h.request("%s/rest/v1/%s" % [_url, TABLE], _headers(), HTTPClient.METHOD_POST, JSON.stringify([row]))


## Dünya listesini çeker: done.call(ok: bool, rows: Array). week "" = genel sıralama, "W2918" = o haftanın tablosu
static func fetch(character: String, done: Callable, week: String = "") -> void:
	if not enabled():
		done.call(false, [])
		return
	flush(func() -> void: _fetch_now(character, done, week, true))


static func _fetch_now(character: String, done: Callable, week: String, filter_week: bool) -> void:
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
	h.request_completed.connect(func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
		h.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 400 and week == "" and filter_week:
			_fetch_now(character, done, week, false)   # tabloda "week" sütunu henüz yok: filtresiz dene
			return
		if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			if week != "":
				print("[Vlys] Haftalık dünya tablosu okunamadı | kod %d | %s" % [code, body.get_string_from_utf8().left(160)])
			done.call(false, [])
			return
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		done.call(data is Array, data if data is Array else []))
	h.request(q, _headers(), HTTPClient.METHOD_GET)


static func _row(e: Dictionary) -> Dictionary:
	var r := {
		"name": String(e.get("name", "?")).left(18), "hero": String(e.get("char", "")),   # tablo sütunu: hero (okurken char:hero)
		"danger": int(e.get("danger", 1)), "wave": int(e.get("wave", 0)), "kills": int(e.get("kills", 0)),
		"bosses": int(e.get("bosses", 0)), "score": int(e.get("score", 0)), "time": int(e.get("time", 0)),
		"ver": String(ProjectSettings.get_setting("application/config/version", "")),
	}
	if String(e.get("week", "")) != "":
		r["week"] = String(e["week"])
	return r
