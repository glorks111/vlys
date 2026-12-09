class_name AdMobNative
extends Node
## Gerçek AdMob (yalnızca Android APK'da): Poing Studios AdMob eklentisinin Android tekillerine
## (PoingGodotAdMob*) doğrudan bağlanır. Eklentinin GDScript sınıflarına bağımlı değildir; bu yüzden
## Web sürümü ve testler eklenti olmadan da derlenir. Eklenti CI'da Android derlemesine eklenir (web-build.yml).
## Akış: izin (UMP, AB/TR için) -> MobileAds.initialize -> geçiş + ödüllü reklamı önceden yükle.
## Gösterilen reklam kapanınca yenisi yüklenir.

signal finished(result: bool)   ## tam ekran reklam kapandı (ödüllüde: ödül kazanıldı mı)

const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"   ## Google'ın resmi test birimleri
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const CFG_PATH := "res://data/ads/admob.cfg"
const RETRY := 30.0

var _admob: Object
var _inter: Object
var _rew: Object
var _consent: Object
var _ump: Object

var interstitial_id := TEST_INTERSTITIAL
var rewarded_id := TEST_REWARDED
var test_mode := true
var initialized := false     ## SDK başlatma TAMAMLANDI (yeni SDK: tamamlanmadan reklam yüklemek uygulamayı çökertir)
var _init_started := false
const EXPIRE := 3000.0       ## sn: bundan eski yüklü reklam yeniden yüklenir
var _inter_time := 0.0
var _rew_time := 0.0
var inter_status := "-"      ## tanı (Ayarlar > Reklam durumu)
var rew_status := "-"

var _inter_uid := -1        ## yüklenmiş geçiş reklamı (-1 = yok)
var _rew_uid := -1
var _inter_loading := false
var _rew_loading := false
var _earned := false
var _showing := false


const GUARD_PATH := "user://ads_guard.cfg"


## Çökme koruması: reklam başlatılırken uygulama kapandıysa bir sonraki açılışta reklamsız açılır
## (oyun her durumda açılabilsin), sonraki açılışta tekrar denenir.
static func crashed_last_time() -> bool:
	var c := ConfigFile.new()
	if c.load(GUARD_PATH) != OK or not bool(c.get_value("ads", "pending", false)):
		return false
	_set_guard(false)
	return true


static func _set_guard(pending: bool) -> void:
	var c := ConfigFile.new()
	c.set_value("ads", "pending", pending)
	c.save(GUARD_PATH)


static func available() -> bool:
	return Engine.has_singleton("PoingGodotAdMob") and Engine.has_singleton("PoingGodotAdMobInterstitialAd") \
		and Engine.has_singleton("PoingGodotAdMobRewardedAd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		test_mode = bool(cfg.get_value("admob", "test_mode", true))
		if not test_mode:
			interstitial_id = str(cfg.get_value("admob", "interstitial", TEST_INTERSTITIAL))
			rewarded_id = str(cfg.get_value("admob", "rewarded", TEST_REWARDED))
	_admob = Engine.get_singleton("PoingGodotAdMob")
	_inter = Engine.get_singleton("PoingGodotAdMobInterstitialAd")
	_rew = Engine.get_singleton("PoingGodotAdMobRewardedAd")
	if Engine.has_singleton("PoingGodotAdMobConsentInformation"):
		_consent = Engine.get_singleton("PoingGodotAdMobConsentInformation")
	if Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform"):
		_ump = Engine.get_singleton("PoingGodotAdMobUserMessagingPlatform")
	_connect(_inter, "on_interstitial_ad_loaded", _on_inter_loaded)
	_connect(_inter, "on_interstitial_ad_failed_to_load", _on_inter_failed)
	_connect(_inter, "on_interstitial_ad_dismissed_full_screen_content", _on_inter_closed)
	_connect(_inter, "on_interstitial_ad_failed_to_show_full_screen_content", _on_inter_show_failed)
	_connect(_rew, "on_rewarded_ad_loaded", _on_rew_loaded)
	_connect(_rew, "on_rewarded_ad_failed_to_load", _on_rew_failed)
	_connect(_rew, "on_rewarded_ad_dismissed_full_screen_content", _on_rew_closed)
	_connect(_rew, "on_rewarded_ad_failed_to_show_full_screen_content", _on_rew_show_failed)
	_connect(_rew, "on_rewarded_ad_user_earned_reward", _on_rew_earned)
	_connect(_admob, "on_initialization_complete", _on_init_complete)
	print("[Vlys] AdMob: eklenti bulundu | %s" % ("TEST reklamları" if test_mode else "gerçek reklamlar"))
	# açılışı yormamak için biraz bekle (ilk ekran çizilsin)
	get_tree().create_timer(2.0, true, false, true).timeout.connect(_request_consent)


func _connect(obj: Object, sig: String, c: Callable) -> void:
	if obj and obj.has_signal(sig) and not obj.is_connected(sig, c):
		obj.connect(sig, c, CONNECT_DEFERRED)


# ---------------- İzin (UMP) ----------------

func _request_consent() -> void:
	_set_guard(true)
	get_tree().create_timer(25.0, true, false, true).timeout.connect(func() -> void: _set_guard(false))
	if _consent == null or _ump == null:
		_init_sdk()
		return
	_connect(_consent, "on_consent_info_updated_success", _on_consent_updated)
	_connect(_consent, "on_consent_info_updated_failure", func(_e: Dictionary) -> void: _init_sdk())
	_consent.update({"tag_for_under_age_of_consent": false, "consent_debug_settings": null})


func _on_consent_updated() -> void:
	# 2 = REQUIRED: form gösterilmeli (AB/İngiltere vb.). Diğerlerinde doğrudan başla.
	if int(_consent.get_consent_status()) == 2 and bool(_consent.get_is_consent_form_available()):
		_connect(_ump, "on_consent_form_load_success_listener", func(uid: int) -> void: _ump.show(uid))
		_connect(_ump, "on_consent_form_load_failure_listener", func(_e: Dictionary) -> void: _init_sdk())
		_connect(_ump, "on_consent_form_dismissed", func(_uid: int, _e: Dictionary) -> void: _init_sdk())
		_ump.load_consent_form()
	else:
		_init_sdk()


## Gizlilik seçenekleri formu (Ayarlar'dan açılabilir; AB'de zorunlu giriş noktası)
func privacy_options_required() -> bool:
	return _consent != null and int(_consent.get_privacy_options_requirement_status()) == 2


func show_privacy_options() -> void:
	if _ump:
		_ump.show_privacy_options_form()


# ---------------- Başlatma + yükleme ----------------

func _init_sdk() -> void:
	if _init_started:
		return
	_init_started = true
	_admob.initialize()
	print("[Vlys] AdMob: başlatılıyor")


## Başlatma bitti: artık reklam yüklenebilir
func _on_init_complete(_status: Dictionary) -> void:
	if initialized:
		return
	initialized = true
	print("[Vlys] AdMob: başlatıldı")
	_load_inter()
	_load_rew()


func _request() -> Dictionary:
	return {"mediation_extras": {}, "extras": {}, "google_request_agent": "Godot-PoingStudios-5.1.0"}


func _load_inter() -> void:
	if not initialized or _inter_loading or _inter_uid >= 0:
		return
	_inter_loading = true
	inter_status = "yükleniyor"
	var uid: int = _inter.create()
	var kw: Array[String] = []
	_inter.load(interstitial_id, _request(), kw, uid)


func _load_rew() -> void:
	if not initialized or _rew_loading or _rew_uid >= 0:
		return
	_rew_loading = true
	rew_status = "yükleniyor"
	var uid: int = _rew.create()
	var kw: Array[String] = []
	_rew.load(rewarded_id, _request(), kw, uid)


func _on_inter_loaded(uid: int) -> void:
	_inter_loading = false
	_inter_uid = uid
	_inter_time = Time.get_ticks_msec() / 1000.0
	inter_status = "hazır"
	print("[Vlys] AdMob: geçiş reklamı hazır")


func _on_inter_failed(_uid: int, err: Dictionary) -> void:
	_inter_loading = false
	inter_status = "hata: %s (kod %s)" % [str(err.get("message", "?")), str(err.get("code", "?"))]
	print("[Vlys] AdMob: geçiş reklamı yüklenemedi: %s" % str(err.get("message", err)))
	get_tree().create_timer(RETRY, true, false, true).timeout.connect(_load_inter)


func _on_rew_loaded(uid: int) -> void:
	_rew_loading = false
	_rew_uid = uid
	_rew_time = Time.get_ticks_msec() / 1000.0
	rew_status = "hazır"
	print("[Vlys] AdMob: ödüllü reklam hazır")


func _on_rew_failed(_uid: int, err: Dictionary) -> void:
	_rew_loading = false
	rew_status = "hata: %s (kod %s)" % [str(err.get("message", "?")), str(err.get("code", "?"))]
	print("[Vlys] AdMob: ödüllü reklam yüklenemedi: %s" % str(err.get("message", err)))
	get_tree().create_timer(RETRY, true, false, true).timeout.connect(_load_rew)


# ---------------- Gösterme ----------------

func interstitial_loaded() -> bool:
	_expire_check()
	return _inter_uid >= 0 and not _showing


## AdMob yüklenen reklamı ~1 saat sonra geçersiz sayar (uzun Sonsuz Mod run'ı): 50 dk'dan eskiyse yenisini yükle
func _expire_check() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _inter_uid >= 0 and not _showing and now - _inter_time > EXPIRE:
		_inter.destroy(_inter_uid)
		_inter_uid = -1
		inter_status = "süresi doldu, yenileniyor"
		_load_inter()
	if _rew_uid >= 0 and not _showing and now - _rew_time > EXPIRE:
		_rew.destroy(_rew_uid)
		_rew_uid = -1
		rew_status = "süresi doldu, yenileniyor"
		_load_rew()


func rewarded_loaded() -> bool:
	_expire_check()
	return _rew_uid >= 0 and not _showing


func showing() -> bool:
	return _showing


## Geçiş reklamını gösterir; kapanınca finished(true) yayar.
func show_interstitial() -> bool:
	if not interstitial_loaded():
		return false
	_showing = true
	_inter.show(_inter_uid)
	return true


## Ödüllü reklamı gösterir; kapanınca finished(ödül kazanıldı mı) yayar.
func show_rewarded() -> bool:
	if not rewarded_loaded():
		return false
	_showing = true
	_earned = false
	_rew.show(_rew_uid)
	return true


func _on_inter_closed(uid: int) -> void:
	_inter.destroy(uid)
	_inter_uid = -1
	_done(true)
	_load_inter()


func _on_inter_show_failed(uid: int, _err: Dictionary) -> void:
	_on_inter_closed(uid)


func _on_rew_earned(_uid: int, _item: Dictionary) -> void:
	_earned = true


func _on_rew_closed(uid: int) -> void:
	_rew.destroy(uid)
	_rew_uid = -1
	# ödül sinyali kapanıştan hemen sonra gelebilir: bir kare bekle
	await get_tree().process_frame
	_done(_earned)
	_load_rew()


func _on_rew_show_failed(uid: int, _err: Dictionary) -> void:
	_earned = false
	_on_rew_closed(uid)


func _done(result: bool) -> void:
	_showing = false
	finished.emit(result)
