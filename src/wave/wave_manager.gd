class_name WaveManager
extends Node
## Dalga zamanlayıcısı. Aşama 1'de: geri sayım ve dalga bitişi.
## Aşama 4'te: düşman doğurma (kırmızı X uyarısı), tür seçimi, elit/boss dalgaları eklenecek.

signal wave_finished(wave: int)

var config: WaveConfig
var wave: int = 0
var time_left: float = 0.0
var running: bool = false
var _last_whole_second: int = -1


func start_wave(p_wave: int) -> void:
	if config == null:
		config = RunState.get_config()
	wave = p_wave
	time_left = config.wave_duration(wave)
	_last_whole_second = -1
	running = true
	Events.wave_started.emit(wave, time_left)


func stop() -> void:
	running = false


func _process(delta: float) -> void:
	if not running:
		return
	time_left = maxf(time_left - delta, 0.0)
	var whole := ceili(time_left)
	if whole != _last_whole_second:   # HUD'u her karede değil, saniyede bir güncelle
		_last_whole_second = whole
		Events.wave_timer_changed.emit(time_left)
	if time_left <= 0.0:
		running = false
		Events.wave_finished.emit(wave)
		wave_finished.emit(wave)
