class_name UiSound
## Arayüz sesleri: dosya gerektirmeden kodla üretilen kısa sesler (AudioStreamWAV).

static var _hover: AudioStreamWAV
static var _click: AudioStreamWAV
static var _dash: AudioStreamWAV


static func clear_cache() -> void:
	_hover = null
	_click = null
	_dash = null


static func hover() -> void:
	if _hover == null:
		_hover = _tone(1400.0, 0.035, 0.18, 0.0)
	Audio.play_sfx(_hover, -6.0, 0.05)


static func dash() -> void:
	if _dash == null:
		_dash = _tone(600.0, 0.14, 0.35, 0.7)
	Audio.play_sfx(_dash, -4.0, 0.1)


static func click() -> void:
	if _click == null:
		_click = _tone(180.0, 0.12, 0.5, 0.35)
	Audio.play_sfx(_click, -2.0, 0.05)


## freq: Hz, dur: sn, vol: 0..1, noise: 0..1 (metalik/darbe hissi için gürültü karışımı)
static func _tone(freq: float, dur: float, vol: float, noise: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq)
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 6.0 / dur) * minf(1.0, t * 800.0)
		var f := freq * (1.0 - 0.4 * t / dur)
		var v := sin(TAU * f * t) * (1.0 - noise) + rng.randf_range(-1.0, 1.0) * noise
		var s := int(clampf(v * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w
