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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	load_settings()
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
	cfg.save(PATH)


func apply() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	TranslationServer.set_locale(locale)
	Events.settings_changed.emit()


## Ayarlar ekranından tek bir değeri değiştirmek için: Settings.set_option("vibration", false)
func set_option(key: String, value: Variant) -> void:
	if not (key in self):
		push_warning("Bilinmeyen ayar: %s" % key)
		return
	set(key, value)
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
