extends Node
## Oyuncu ayarları: ses, titreşim, ekran sarsıntısı, efektler, dil.
## user://settings.cfg dosyasına kaydedilir.

const PATH := "user://settings.cfg"
const SUPPORTED_LOCALES := ["tr", "en"]

var music_volume: float = 0.8
var sfx_volume: float = 1.0
var vibration: bool = true
var screen_shake: bool = true
var damage_numbers: bool = true
var particles: bool = true
var locale: String = ""
## Grafik kalitesi: auto = yüksekle başlar, FPS uzun süre düşük kalırsa düşüğe iner
var quality: String = "auto"   ## "auto" | "high" | "low"
var show_fps: bool = false

## Şu an uygulanan kalite (auto modunda oturum içinde düşebilir)
var low_graphics: bool = false
var _auto_dropped: bool = false
var _fps_acc: float = 0.0
var _fps_frames: int = 0
var _fps_bad_windows: int = 0
var _fps_layer: CanvasLayer
var _fps_label: Label
var _fps_t: float = 0.0
var _perf: bool = false
var _scale_pending: bool = false
var _perf_t: float = 2.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	# Tüm arayüzün yazı tipi: Oswald (tema varsayılanı + kodla çizilen metinler için yedek font)
	ThemeDB.fallback_font = UiFonts.UI
	var theme := load("res://assets/ui/main_theme.tres") as Theme
	if theme:
		theme.default_font = UiFonts.UI
	load_settings()
	# Mobil: 60 FPS sınırı (A34 gibi 90/120 Hz ekranlarda oyun 120'de çizmeye çalışıp ısınıyor -> işlemci kısılıyor
	# -> FPS düşüyor). Fizik geride kalınca kare başına en çok 2 adım: yavaş karede 4 adım hesaplayıp daha da
	# yavaşlama (ölüm sarmalı) olmasın.
	if OS.has_feature("mobile"):
		Engine.max_fps = 60
		Engine.max_physics_steps_per_frame = 2
	_perf = GameArgs.has("--perf")
	if GameArgs.has("--fps"):
		show_fps = true
	apply()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		locale = _detect_locale()
		return
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	vibration = bool(cfg.get_value("feel", "vibration", vibration))
	screen_shake = bool(cfg.get_value("feel", "screen_shake", screen_shake))
	damage_numbers = bool(cfg.get_value("feel", "damage_numbers", damage_numbers))
	particles = bool(cfg.get_value("feel", "particles", particles))
	locale = str(cfg.get_value("general", "locale", _detect_locale()))
	quality = str(cfg.get_value("graphics", "quality", quality))
	if not (quality in ["auto", "high", "low"]):
		quality = "auto"
	show_fps = bool(cfg.get_value("graphics", "show_fps", show_fps))
	_auto_dropped = bool(cfg.get_value("graphics", "auto_dropped", false))   # cihaz zayıfsa bir dahaki açılışta da düşük
	if not (locale in SUPPORTED_LOCALES):
		locale = "en"


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("feel", "vibration", vibration)
	cfg.set_value("feel", "screen_shake", screen_shake)
	cfg.set_value("feel", "damage_numbers", damage_numbers)
	cfg.set_value("feel", "particles", particles)
	cfg.set_value("general", "locale", locale)
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.set_value("graphics", "auto_dropped", _auto_dropped)
	cfg.save(PATH)


func apply() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	TranslationServer.set_locale(locale)
	_apply_quality()
	_update_fps_label()
	Events.settings_changed.emit()


# ---------------- Grafik / performans ----------------

func _apply_quality() -> void:
	var low := quality == "low" or (quality == "auto" and _auto_dropped) \
		or "--low-gfx" in GameArgs.user()
	if low == low_graphics and DrawUtil.shading == not low:
		return
	low_graphics = low
	DrawUtil.shading = not low
	# Düşük: sahne temel çözünürlükte (1280x720 tabanı) çizilip ekrana büyütülür;
	# yüksek DPI telefonlarda/tarayıcıda piksel yükünü büyük ölçüde azaltır.
	_apply_scale_mode()
	print("[Vlys] Grafik kalitesi: %s" % ("düşük" if low else "yüksek"))


## Düşük: sahne temel çözünürlükte çizilip büyütülür. Bu geçiş OYUN SIRASINDA yapılmaz: boss ölümünde FPS düşüp
## otomatik kalite devreye girince bazı telefon/tarayıcılarda ekran siyah kalıyordu. Oyun sürerken yalnızca
## gölgelendirme kapanır; çözünürlük geçişi oyundan çıkınca (menüde) uygulanır.
func _apply_scale_mode() -> void:
	var want := Window.CONTENT_SCALE_MODE_VIEWPORT if low_graphics else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var root := get_tree().root
	if root.content_scale_mode == want:
		_scale_pending = false
		return
	if Game.current != null and is_instance_valid(Game.current) and Game.current.is_inside_tree():
		_scale_pending = true
		return
	root.content_scale_mode = want
	_scale_pending = false


## Otomatik kalite izleme: test/CI argümanlarıyla çalışırken kapalı (ekran görüntüleri sabit kalsın)
func _auto_enabled() -> bool:
	return quality == "auto" and not _auto_dropped and OS.get_cmdline_user_args().is_empty() \
		and DisplayServer.get_name() != "headless"


func _process(delta: float) -> void:
	if _scale_pending and (Game.current == null or not is_instance_valid(Game.current)):
		_apply_scale_mode()
	if _auto_enabled() and not get_tree().paused and Engine.time_scale > 0.5:
		_fps_acc += delta
		_fps_frames += 1
		if _fps_acc >= 3.0:
			var fps := _fps_frames / _fps_acc
			_fps_acc = 0.0
			_fps_frames = 0
			_fps_bad_windows = _fps_bad_windows + 1 if fps < 45.0 else 0
			if _fps_bad_windows >= 2:   # ~6 sn boyunca 45 FPS altı
				_auto_dropped = true
				print("[Vlys] Otomatik grafik: FPS düşük (%.0f), düşük kaliteye geçildi" % fps)
				_apply_quality()
				save_settings()   # sonraki açılışlarda doğrudan düşük başla
	if _perf:
		_perf_t -= delta
		if _perf_t <= 0.0:
			_perf_t = 2.0
			_log_perf()
	if _fps_label:
		_fps_t -= delta
		if _fps_t <= 0.0:
			_fps_t = 0.5
			var f := Engine.get_frames_per_second()
			_fps_label.text = "%d FPS" % f
			_fps_label.modulate = Color("8fe03a") if f >= 50 else (Color("ffd84a") if f >= 30 else Color("ff5a4a"))


## --perf: her 2 sn'de bir kare süresi dökümü (Web: ?perf). Hangi kısmın yavaş olduğunu bulmak için.
func _log_perf() -> void:
	var enemies := Enemy.active.size()
	print("[Vlys] Perf fps=%d process=%.1fms physics=%.1fms nodes=%d draw_calls=%d prims=%d enemies=%d pickups=%d" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		enemies, MaterialPickup.all.size()])


## FPS göstergesi: sağ üstte, duraklat tuşunun hemen solunda (sol üst köşe çentik/yuvarlak köşede kalıyordu).
## Güvenli alan içinde durur; HUD ile aynı SafeAreaMargin kullanılır.
func _update_fps_label() -> void:
	if show_fps and _fps_label == null:
		_fps_layer = CanvasLayer.new()
		_fps_layer.layer = 120
		add_child(_fps_layer)
		var safe := SafeAreaMargin.new()
		safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fps_layer.add_child(safe)
		var root := Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		safe.add_child(root)
		_fps_label = Label.new()
		_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_fps_label.offset_left = -260
		_fps_label.offset_right = -108   # duraklat tuşu 96 px + boşluk
		_fps_label.offset_top = 4
		_fps_label.offset_bottom = 40
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_fps_label.add_theme_font_size_override("font_size", 26)
		_fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_fps_label.add_theme_constant_override("outline_size", 7)
		_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps_label.text = "-- FPS"
		root.add_child(_fps_label)
	elif not show_fps and _fps_label:
		_fps_layer.queue_free()
		_fps_layer = null
		_fps_label = null


## Ayarlar ekranından tek bir değeri değiştirmek için: Settings.set_option("vibration", false)
func set_option(key: String, value: Variant) -> void:
	if not (key in self):
		push_warning("Bilinmeyen ayar: %s" % key)
		return
	set(key, value)
	if key == "quality":
		_auto_dropped = false   # elle seçim otomatik düşürmeyi sıfırlar
	apply()
	save_settings()


func vibrate(duration_ms: int = 30) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func _detect_locale() -> String:
	return "tr" if OS.get_locale_language() == "tr" else "en"


func _ensure_audio_buses() -> void:
	# default_bus_layout.tres yerine otobüsleri koddan garanti ediyoruz.
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)
