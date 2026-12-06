class_name SewerSystem
extends Node2D
## Kanalizasyon: rögar kapaklarından zaman zaman (yeşil uyarıdan sonra) zombi grubu çıkar.
## Oyuncu bir rögarın üstünde 1,2 sn durursa tahtalarla kapatır: o run boyunca bir daha açılmaz.

const SEAL_TIME := 1.2
const WARN_TIME := 2.2
const SEAL_RADIUS := 46.0

var points: Array[Vector2] = []
var sealed: Dictionary = {}    ## index -> true
var active: bool = false
var interval: float = 20.0
var _timer: float = 12.0
var _warn: int = -1
var _warn_t: float = 0.0
var _seal_idx: int = -1
var _seal_t: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	z_index = 1


func start(wave: int) -> void:
	active = wave >= 3 and not points.is_empty()
	interval = maxf(26.0 - wave * 0.6, 12.0)
	_timer = interval * 0.6
	_warn = -1


func stop() -> void:
	active = false
	_warn = -1
	_seal_t = 0.0
	queue_redraw()


func force_eruption(after: float) -> void:
	active = not points.is_empty()
	_timer = after


func _process(delta: float) -> void:
	_t += delta
	var p := Game.get_player()
	if p == null:
		return
	# oyuncu rögarın üstünde: kapatma
	var on := -1
	for i in points.size():
		if not sealed.has(i) and p.global_position.distance_to(points[i]) < SEAL_RADIUS:
			on = i
			break
	if on != -1 and p.controls_enabled:
		if on != _seal_idx:
			_seal_idx = on
			_seal_t = 0.0
		_seal_t += delta
		if _seal_t >= SEAL_TIME:
			sealed[on] = true
			if _warn == on:
				_warn = -1
			Fx.text(points[on] + Vector2(0, -50), tr("EVT_SEWER_SEALED"), Color("c8a24a"))
			DangerLog.once("sewer_seal", "[Vlys] Rögar kapatıldı")
			_seal_idx = -1
			_seal_t = 0.0
	else:
		_seal_idx = -1
		_seal_t = 0.0
	if active:
		_tick_eruptions(delta)
	queue_redraw()


func _tick_eruptions(delta: float) -> void:
	var wm := Game.current.wave_manager if Game.current else null
	if wm == null or not wm.running:
		return
	if _warn >= 0:
		_warn_t -= delta
		if _warn_t <= 0.0:
			var n := clampi(3 + RunState.wave / 3, 3, 10)
			var data := wm.spawn_table.pick(RunState.wave, RunState.rng, RunState.danger_rules())
			if data == null or data.behavior == EnemyData.Behavior.ELITE:
				data = wm.find_enemy(&"crawler")
			for k in n:
				wm.spawn_enemy_now(data, points[_warn] + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 30.0))
			Fx.explosion(points[_warn], 50.0)
			DangerLog.once("sewer", "[Vlys] Kanalizasyondan zombi çıktı")
			_warn = -1
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval * randf_range(0.8, 1.2)
	var choices: Array[int] = []
	var p := Game.get_player()
	for i in points.size():
		if not sealed.has(i) and p.global_position.distance_to(points[i]) > 260.0:
			choices.append(i)
	if choices.is_empty():
		return
	_warn = choices[randi() % choices.size()]
	_warn_t = WARN_TIME


func _draw() -> void:
	for i in points.size():
		var c := points[i]
		if sealed.has(i):
			for k in 3:
				draw_rect(Rect2(c.x - 34, c.y - 16 + k * 12, 68, 9).grow(1.0), Color("1a120c"))
				draw_rect(Rect2(c.x - 34, c.y - 16 + k * 12, 68, 9), Color("7a5232"))
			continue
		if i == _warn:
			var k := 0.5 + 0.5 * sin(_t * 14.0)
			draw_circle(c, 36.0 + k * 6.0, Color(0.4, 1.0, 0.3, 0.25 + 0.2 * k))
			draw_arc(c, 44.0, 0.0, TAU, 32, Color(0.5, 1.0, 0.3, 0.8), 4.0, true)
		if i == _seal_idx and _seal_t > 0.0:
			draw_arc(c, 40.0, -PI / 2.0, -PI / 2.0 + TAU * (_seal_t / SEAL_TIME), 32, Color("ffd23a"), 6.0, true)
