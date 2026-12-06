class_name VirtualJoystick
extends Control
## Dinamik sanal joystick: ekranın neresine dokunulursa orada belirir.
## Parmak halkanın dışına çıkarsa halka parmağı takip eder (yüzen joystick).
## Yalnızca hareket yönü verir; get_vector() -> uzunluğu 0..1 olan Vector2.
## Fareyle de çalışır (project.godot: emulate_touch_from_mouse = true).

@export var active_area_ratio: float = 1.0   ## ekranın soldan ne kadarı joystick alanı (1 = tüm ekran)
@export var max_distance: float = 100.0      ## topuzun merkezden en fazla uzaklığı
@export_range(0.0, 0.9) var dead_zone: float = 0.12
@export var base_radius: float = 92.0
@export var knob_radius: float = 42.0
@export var show_idle_hint: bool = false     ## dokunulmuyorken sol altta soluk ipucu
@export var idle_hint_alpha: float = 0.22

signal double_tapped   ## hızlı çift dokunma (kaçış manevrası)

var _last_tap_ms: int = -10000
var _last_tap_pos: Vector2 = Vector2.ZERO

var enabled: bool = true:
	set(v):
		enabled = v
		if not v:
			release()

## Bu kontrollerin üstüne dokunmak joystick başlatmaz (ör. duraklatma butonu)
var blocked_controls: Array[Control] = []

var _touch_index: int = -1
var _base_pos: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO
var _output: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # butonların önünü kesmesin
	Events.game_paused.connect(func(_paused: bool) -> void: release())
	resized.connect(queue_redraw)


func get_vector() -> Vector2:
	return _output


func is_touching() -> bool:
	return _touch_index != -1


func release() -> void:
	_touch_index = -1
	_output = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		release()


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and _in_active_area(touch.position):
			_touch_index = touch.index
			var now := Time.get_ticks_msec()
			if now - _last_tap_ms < 300 and touch.position.distance_to(_last_tap_pos) < 120.0:
				double_tapped.emit()
				_last_tap_ms = -10000
			else:
				_last_tap_ms = now
				_last_tap_pos = touch.position
			_base_pos = _clamp_base(_to_local(touch.position))
			_knob_pos = _to_local(touch.position)
			_update_output()
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _touch_index:
			release()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index != _touch_index:
			return
		var p := _to_local(drag.position)
		var offset := p - _base_pos
		if offset.length() > max_distance:
			# Halkayı parmağın peşinden sürükle
			_base_pos = _clamp_base(p - offset.normalized() * max_distance)
		_knob_pos = p
		_update_output()
		get_viewport().set_input_as_handled()


func _update_output() -> void:
	var offset := _knob_pos - _base_pos
	var strength := offset.length() / max_distance
	if strength < dead_zone:
		_output = Vector2.ZERO
	else:
		_output = offset.normalized() * clampf(remap(strength, dead_zone, 1.0, 0.0, 1.0), 0.0, 1.0)
	queue_redraw()


func _in_active_area(screen_pos: Vector2) -> bool:
	for c in blocked_controls:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(screen_pos):
			return false
	var p := _to_local(screen_pos)
	return p.x >= 0.0 and p.y >= 0.0 and p.x <= size.x * active_area_ratio and p.y <= size.y


func _clamp_base(p: Vector2) -> Vector2:
	var m := base_radius * 0.6
	return Vector2(clampf(p.x, m, size.x - m), clampf(p.y, m, size.y - m))


func _to_local(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos


func _idle_position() -> Vector2:
	return Vector2(base_radius + 70.0, size.y - base_radius - 50.0)


func _draw() -> void:
	if is_touching():
		var knob := _base_pos + (_knob_pos - _base_pos).limit_length(max_distance)
		_draw_stick(_base_pos, knob, 1.0)
	elif show_idle_hint and enabled:
		_draw_stick(_idle_position(), _idle_position(), idle_hint_alpha)


func _draw_stick(base: Vector2, knob: Vector2, alpha: float) -> void:
	var outline := Color(0.168627, 0.113725, 0.180392, 0.9 * alpha)
	draw_circle(base, base_radius, Color(0.168627, 0.113725, 0.180392, 0.35 * alpha))
	draw_arc(base, base_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.55 * alpha), 6.0, true)
	draw_circle(knob, knob_radius + 3.0, outline)
	draw_circle(knob, knob_radius - 2.0, Color(1, 1, 1, 0.85 * alpha))
