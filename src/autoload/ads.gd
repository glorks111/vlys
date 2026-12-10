extends Node
## Reklam yöneticisi. Android APK'da gerçek AdMob (src/ads/admob_native.gd, kimlikler data/ads/admob.cfg),
## Web'de / eklentisiz derlemede TEST REKLAMI ekranı (yerleşimleri denemek için).
## Zorunlu geçiş reklamı: run sonu + dalga arası mağaza (sıklık sınırlı). Banner: ana menü.
## Ödüllü: canlanma, elmas x2, mağaza yenileme, boss sandığı yenileme, günlük hediye.
## Kullanım: await Ads.interstitial("shop")  /  if await Ads.rewarded("revive"): ...
## Testlerde (komut satırı argümanı varken) kapalıdır; --ads ile açılır. Reklamsız paket: meta["ad_free"].

# ---- Sıklık ayarları (tek yerden) ----
const SHOP_EVERY_WAVES := 4      ## dalga arası geçiş reklamı: her 4 dalgada bir (4, 8, 12, 16, 20. dalgadan sonra, mağazadan önce)
const ENDLESS_EVERY_WAVES := 3   ## Sonsuz Mod'da her 3 dalgada bir (23, 26, 29...)
const RUN_END_GAP := 60.0         ## run sonu geçiş reklamı: son reklamdan en az 1 dk sonra
const FREE_RUNS := 1              ## ilk N run'da zorunlu reklam yok
const SKIP_AFTER := 5.0           ## geçiş reklamı kaç sn sonra geçilebilir
const REWARD_LEN := 6.0           ## test ödüllü reklam süresi
const DAILY_GIFTS := 3            ## günlük hediye hakkı
const DAILY_GIFT_GEMS := 5

signal banner_changed
signal ad_free_changed

var _last_ad := -1000.0           ## son tam ekran reklamın zamanı (sn, oturum)
var _layer: CanvasLayer
var _banner: Control
var _banner_wanted := false
var _busy := false
var _owed := false                ## sırası gelen dalga arası reklamı o an hazır değildi: bir sonraki mağazada gösterilir
var _native: AdMobNative       ## gerçek AdMob (yalnızca Android, eklenti varsa)
var billing: PlayBilling       ## Google Play satın alma: Reklamları Kaldır (yalnızca Android, eklenti varsa)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	if AdMobNative.available() and AdMobNative.crashed_last_time():
		print("[Vlys] AdMob: önceki açılışta reklam başlatılırken kapandı; bu açılış reklamsız")
	elif AdMobNative.available():
		_native = AdMobNative.new()
		add_child(_native)
	if PlayBilling.available():
		billing = PlayBilling.new()
		billing.changed.connect(ad_free_changed.emit)
		add_child(billing)


## Tanı metni (Ayarlar > Reklam durumu): neden reklam çıkmadığını telefonda görmek için
func status_text() -> String:
	var head := "runs %d · geçiş: her %d dalgada (sonsuz %d)" % [_runs(), SHOP_EVERY_WAVES, ENDLESS_EVERY_WAVES]
	if ad_free():
		head += " · REKLAMSIZ"
	if billing:
		head += " · satın alma: " + billing.status
	if _native == null:
		return "AdMob yok (%s) · %s" % ["web/test" if not OS.has_feature("android") else "kapalı", head]
	return "%s · başlatma: %s · geçiş: %s · ödüllü: %s · %s" % [
		"TEST" if _native.test_mode else "GERÇEK", "tamam" if _native.initialized else ("sürüyor" if _native._init_started else "bekliyor"),
		_native.inter_status, _native.rew_status, head]


# ---------------- Reklamları Kaldır (satın alma) ----------------

## Satın alma butonu gösterilsin mi? (Play sürümü + henüz alınmamış; testte --iap-test)
func can_buy_ad_free() -> bool:
	return not ad_free() and iap_available()


## Buton yazısı için fiyat ("" = henüz Play'den gelmedi)
func ad_free_price() -> String:
	return iap_price(Products.REMOVE_ADS)


## Satın alma ekranını açar. Sonuç Ads.ad_free_changed ile gelir.
func buy_ad_free() -> bool:
	return iap_buy(Products.REMOVE_ADS)


# ---------------- Gerçek parayla ürünler (Products) ----------------

## Satın alma yapılabilir mi? (Play'den kurulan Android sürümü; testte --iap-test)
func iap_available() -> bool:
	return billing != null or GameArgs.has("--iap-test")


## Ürünün Play fiyatı ("" = henüz bilinmiyor / satın alma yok)
func iap_price(id: String) -> String:
	if billing:
		return String(billing.prices.get(id, ""))
	return "TEST" if GameArgs.has("--iap-test") else ""


## Satın alma ekranını açar. Sonuç ad_free_changed sinyaliyle gelir (arayüz yenilensin).
func iap_buy(id: String) -> bool:
	if billing:
		return billing.buy(id)
	if GameArgs.has("--iap-test"):   # test: hemen satın alınmış say
		print("[Vlys] Test satın alma: %s" % id)
		Products.grant(id)
		if id == Products.REMOVE_ADS:
			on_ad_free()
		else:
			ad_free_changed.emit()
		return true
	return false


## Reklamsızlık açıldı: banner kalksın, arayüz yenilensin
func on_ad_free() -> void:
	_update_banner()
	ad_free_changed.emit()


func is_native() -> bool:
	return _native != null


## Tam ekran reklam şu an açık mı? (oyun arka plana atılmış sayılmasın)
func showing() -> bool:
	return _busy


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func ad_free() -> bool:
	return bool(SaveManager.meta.get("ad_free", false))


## Reklamlar açık mı? (testte/headless kapalı; --ads ile açılır; --no-ads kapatır)
func enabled() -> bool:
	if DisplayServer.get_name() == "headless" or GameArgs.has("--no-ads"):
		return false
	if OS.has_feature("android") and _native == null:   # telefonda sahte test ekranı gösterilmez
		return false
	if GameArgs.has("--ads"):
		return true
	for a in GameArgs.user():   # test argümanı varsa (CI, ?test-wave=...) reklam yok
		if a != "--play":
			return false
	return true


func _runs() -> int:
	return int((SaveManager.meta.get("stats", {}) as Dictionary).get("runs", 0))


# ---------------- Geçiş reklamı (zorunlu) ----------------

func interstitial_ready(placement: String) -> bool:
	if not enabled() or ad_free() or _busy or RunState.tutorial:
		return false
	if _runs() < FREE_RUNS and not GameArgs.has("--ads"):
		return false
	var due := GameArgs.has("--ads-now")
	if placement == "shop":
		due = due or _owed or shop_ad_due(RunState.wave - 1)   # mağaza açılırken RunState.wave = biten dalga + 1
	else:
		due = due or _now() - _last_ad >= RUN_END_GAP
	if due and _native and not _native.interstitial_loaded():
		if placement == "shop":
			_owed = true   # reklam henüz yüklenmedi: hakkı kaybolmasın, sonraki mağazada
			print("[Vlys] Reklam: geçiş hazır değil (%s), sonraki mağazaya ertelendi" % _native.inter_status)
		return false
	return due


## Bu dalga bittikten sonra mağazadan önce reklam var mı? Ana oyun: her 4 dalga (4, 8, 12, 16, 20); Sonsuz: her 3 dalga (23, 26...)
static func shop_ad_due(finished: int) -> bool:
	var total := RunState.get_config().total_waves
	if finished <= 0:
		return false
	if finished <= total:
		return finished % SHOP_EVERY_WAVES == 0
	return (finished - total) % ENDLESS_EVERY_WAVES == 0


## Uygunsa geçiş reklamı gösterir; bitince döner (await edilebilir).
func interstitial(placement: String) -> void:
	if not interstitial_ready(placement):
		return
	print("[Vlys] Reklam: geçiş (%s)" % placement)
	_owed = false
	await _show_ad(false, placement)
	_last_ad = _now()


# ---------------- Ödüllü reklam (isteğe bağlı) ----------------

func rewarded_ready(_placement: String = "") -> bool:
	if _native:
		return not _busy and _native.rewarded_loaded()
	return enabled() and not _busy


## Ödüllü reklam: izlenip bitirilirse true. Reklamsız pakette reklamsız true.
func rewarded(placement: String) -> bool:
	if ad_free():
		print("[Vlys] Reklam: ödül (reklamsız paket) %s" % placement)
		return true
	if not rewarded_ready(placement):
		return false
	print("[Vlys] Reklam: ödüllü (%s)" % placement)
	var ok: bool = await _show_ad(true, placement)
	_last_ad = _now()   # ödüllü reklamdan hemen sonra zorunlu reklam çıkmasın
	print("[Vlys] Reklam: ödüllü %s -> %s" % [placement, "ödül verildi" if ok else "kapatıldı"])
	return ok


# ---------------- Günlük sayaçlar ----------------

func _daily() -> Dictionary:
	var today := Time.get_date_string_from_system()
	var d: Dictionary = SaveManager.meta.get("ads_daily", {})
	if String(d.get("date", "")) != today:
		d = {"date": today}
		SaveManager.meta["ads_daily"] = d
	return d


func daily_left(key: String, cap: int) -> int:
	return maxi(cap - int(_daily().get(key, 0)), 0)


func daily_use(key: String) -> void:
	var d := _daily()
	d[key] = int(d.get(key, 0)) + 1
	SaveManager.save_meta()


# ---------------- Banner ----------------

func show_banner() -> void:
	_banner_wanted = true
	_update_banner()


func hide_banner() -> void:
	_banner_wanted = false
	_update_banner()


func banner_visible() -> bool:
	return is_instance_valid(_banner) and _banner.visible


func _update_banner() -> void:
	var want := _banner_wanted and enabled() and not ad_free() and not _busy and _native == null   # gerçek banner yok
	if want and not is_instance_valid(_banner):
		_banner = _make_banner()
		_layer.add_child(_banner)
	if is_instance_valid(_banner):
		_banner.visible = want
	banner_changed.emit()


func _make_banner() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -240
	p.offset_right = 240
	p.offset_top = -50
	p.offset_bottom = 0
	var st := StyleBoxFlat.new()
	st.bg_color = Color("f2f2f2")
	st.border_color = Color("4285f4")
	st.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", st)
	var l := UiKit.label(tr("AD_TEST_BANNER"), 18, Color("303030"))
	l.add_theme_constant_override("outline_size", 0)
	p.add_child(l)
	root.add_child(p)
	return root


# ---------------- Gösterim ----------------

## Gerçek AdMob varsa onu, yoksa test ekranını gösterir. Ödüllüde: ödül kazanıldı mı.
func _show_ad(reward: bool, placement: String) -> bool:
	if _native == null:
		return await _show_test_ad(reward, placement)
	_busy = true
	var was_paused := get_tree().paused
	get_tree().paused = true
	var ok := _native.show_rewarded() if reward else _native.show_interstitial()
	var result := false
	if ok:
		result = await _native.finished
	get_tree().paused = was_paused
	_busy = false
	return result


# ---------------- Test reklam ekranı ----------------

## Tam ekran test reklamı. Ödüllüde: süre dolunca true, erken kapatınca false.
func _show_test_ad(reward: bool, placement: String) -> bool:
	_busy = true
	_update_banner()
	var was_paused := get_tree().paused
	get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("101418")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	box.add_child(UiKit.label(tr("AD_TEST_TITLE"), 64, Color("4fc3f7")))
	box.add_child(UiKit.label(tr("AD_REWARDED") if reward else tr("AD_INTERSTITIAL"), 28, Color.WHITE))
	box.add_child(UiKit.label(tr("AD_PLACE_" + placement.to_upper()), 22, Color("a8b0b8")))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(520, 18)
	bar.show_percentage = false
	bar.max_value = REWARD_LEN if reward else SKIP_AFTER
	box.add_child(bar)
	var info := UiKit.label("", 22, Color("e0e0e0"))
	box.add_child(info)
	var close := UiKit.button("X", 30, Vector2(72, 72), Color("3a3f45"))
	close.anchor_left = 1.0
	close.anchor_right = 1.0
	close.offset_left = -96
	close.offset_right = -24
	close.offset_top = 24
	close.offset_bottom = 96
	root.add_child(close)
	var state := {"t": 0.0, "done": false, "result": false}
	close.visible = reward   # ödüllüde erken kapatılabilir (ödül yok); geçişte süre dolunca çıkar
	close.pressed.connect(func() -> void:
		state["done"] = true)
	var total := bar.max_value
	while not state["done"]:
		await get_tree().process_frame
		state["t"] = float(state["t"]) + get_process_delta_time()
		var t: float = state["t"]
		bar.value = minf(t, total)
		var left := ceili(maxf(total - t, 0.0))
		if reward:
			info.text = tr("AD_REWARD_IN").format({"n": left}) if t < total else tr("AD_REWARD_DONE")
			if t >= total + 0.4:
				state["result"] = true
				state["done"] = true
		else:
			info.text = tr("AD_SKIP_IN").format({"n": left}) if t < total else tr("AD_SKIP_NOW")
			close.visible = t >= total
			if GameArgs.has("--ads-autoclose") and t >= total + 0.3:
				state["done"] = true
	root.queue_free()
	get_tree().paused = was_paused
	_busy = false
	_update_banner()
	return bool(state["result"])


## Ödüllü reklam teklif penceresi (ör. "Reklam izle, canlan"). Süre dolarsa / Hayır'a basılırsa false.
## Evet'e basılıp reklam sonuna kadar izlenirse true.
func offer(placement: String, title: String, body: String, yes_text: String, timeout: float = 8.0) -> bool:
	if not ad_free() and not rewarded_ready(placement):
		return false
	var was_paused := get_tree().paused
	get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.02, 0.03, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.card_style(Color("d04040"), 0.0, 6))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(560, 0)
	panel.add_child(box)
	box.add_child(UiKit.label(title, 46, Color("ff6a5a")))
	var b := UiKit.label(body, 24, Color("f0e0e0"))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(b)
	var ring := ProgressBar.new()
	ring.custom_minimum_size = Vector2(0, 12)
	ring.show_percentage = false
	ring.max_value = timeout
	ring.value = timeout
	box.add_child(ring)
	var yes := UiKit.button(yes_text, 30, Vector2(0, 80), Color("2f8f4e"))
	box.add_child(yes)
	var no := UiKit.button(tr("AD_NO_THANKS"), 22, Vector2(0, 52), Color("5a4570"))
	box.add_child(no)
	var state := {"t": timeout, "choice": 0}
	yes.pressed.connect(func() -> void: state["choice"] = 1)
	no.pressed.connect(func() -> void: state["choice"] = -1)
	print("[Vlys] Reklam teklifi: %s" % placement)
	while int(state["choice"]) == 0:
		await get_tree().process_frame
		state["t"] = float(state["t"]) - get_process_delta_time()
		ring.value = float(state["t"])
		if float(state["t"]) <= 0.0:
			state["choice"] = -1
		if GameArgs.has("--ads-accept") and float(state["t"]) < timeout - 1.0:
			state["choice"] = 1
	root.queue_free()
	var ok := false
	if int(state["choice"]) == 1:
		ok = await rewarded(placement)
	get_tree().paused = was_paused
	return ok
