extends Node
## Ses yöneticisi: sabit sayıda AudioStreamPlayer'ı döngüsel kullanır (ses havuzu).
## Aynı ses çok sık çalınırsa (100 düşman aynı anda ölünce) kısa süreli tekrarlar atlanır.

const SFX_VOICES := 24
const MIN_REPEAT_MS := 40

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_played: Dictionary = {}   # stream instance id -> msec
var _music: AudioStreamPlayer
var sfx_cache: Dictionary = {}   ## Sfx kayıt defterinin yüklenmiş sesleri (statik değil: kapanışta düğümle birlikte serbest kalır)
var _hitstop_active: bool = false
var _last_hitstop_ms: int = -100000
## Ekransız (CI) çalışmada ses donanımı yok: oynatmalar kapanışta serbest kalmayıp sızıntı uyarısı
## verdiği için sesler yüklenir (doğrulanır) ama çalınmaz.
var _silent: bool = DisplayServer.get_name() == "headless"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)


## Kapanışta statik ses önbelleklerini boşalt (aksi halde "resources still in use at exit")
func _exit_tree() -> void:
	sfx_cache.clear()
	UiSound.clear_cache()
	if _hitstop_active:
		Engine.time_scale = 1.0
	for p in _sfx_players:
		p.stream = null
	_music.stream = null


func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_variance: float = 0.08, pitch: float = 1.0) -> void:
	if stream == null or _silent:
		return
	var now := Time.get_ticks_msec()
	var id := stream.get_instance_id()
	if now - int(_last_played.get(id, -100000)) < MIN_REPEAT_MS and pitch == 1.0:
		return
	_last_played[id] = now
	var p := _sfx_players[_next_voice]
	_next_voice = (_next_voice + 1) % SFX_VOICES
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_variance, pitch_variance))
	p.play()


func play_music(stream: AudioStream, fade_time: float = 0.6) -> void:
	if stream == null or _music.stream == stream or _silent:
		return
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, fade_time * 0.5)
	tw.tween_callback(func() -> void:
		_music.stream = stream
		_music.volume_db = -40.0
		_music.play())
	tw.tween_property(_music, "volume_db", 0.0, fade_time * 0.5)


func stop_music(fade_time: float = 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -40.0, fade_time)
	tw.tween_callback(_music.stop)


## Hitstop: oyun gerçek zamanda `duration` sn boyunca neredeyse durur (ağır vuruş hissi).
## Kombo yavaş çekimi gibi başka bir zaman ölçeği etkinse karışmaz.
func hitstop(duration: float, scale: float = 0.05) -> void:
	if _hitstop_active or not is_equal_approx(Engine.time_scale, 1.0) or get_tree().paused:
		return
	# Sık tekrarlanan hitstop takılma gibi hissedilir: boss dışı en fazla 2.5 sn'de bir
	var now := Time.get_ticks_msec()
	if duration < 0.15 and now - _last_hitstop_ms < 2500:
		return
	_last_hitstop_ms = now
	_hitstop_active = true
	Engine.time_scale = scale
	get_tree().create_timer(duration, true, false, true).timeout.connect(_end_hitstop.bind(scale))


func _end_hitstop(scale: float) -> void:
	if is_equal_approx(Engine.time_scale, scale):
		Engine.time_scale = 1.0
	_hitstop_active = false
