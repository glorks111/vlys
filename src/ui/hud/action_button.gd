class_name ActionButton
extends Control
## Yuvarlak dokunmatik aksiyon butonu (ULTİ / KAÇIŞ). Doluluk halkası çizer;
## doluyken parlar. Dokunma/fare ile `pressed` yayar.

signal pressed

var label_text: String = ""
var color: Color = Color("ff7a4a")
var fill: float = 1.0          ## 0..1 (ulti: öfke, kaçış: bekleme süresi)
var ready_glow: bool = false
var _t: float = 0.0
var _press_k: float = 0.0


func _init(text: String, col: Color, diameter: float) -> void:
	label_text = text
	color = col
	custom_minimum_size = Vector2(diameter, diameter)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_fill(v: float) -> void:
	fill = clampf(v, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_press_k = maxf(_press_k - delta * 5.0, 0.0)
	if ready_glow and fill >= 1.0 or _press_k > 0.0:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed_now := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed_now = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed_now = true
	if pressed_now:
		_press_k = 1.0
		pressed.emit()
		accept_event()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 4.0
	r *= 1.0 - _press_k * 0.08
	var full := fill >= 1.0
	if full and ready_glow:
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		draw_circle(c, r + 6.0 + pulse * 4.0, Color(color, 0.18 + 0.15 * pulse))
	draw_circle(c, r, Color(0.08, 0.07, 0.08, 0.72))
	if fill > 0.0 and not full:
		draw_arc(c, r - 5.0, -PI / 2.0, -PI / 2.0 + TAU * fill, 40, Color(color, 0.8), 7.0, true)
	draw_arc(c, r, 0.0, TAU, 48, Color(color, 1.0 if full else 0.45), 3.0, true)
	if full:
		draw_circle(c, r - 9.0, Color(color, 0.32))
	var font := get_theme_default_font()
	var fs := int(r * 0.42)
	var ts := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	var pos := c + Vector2(-ts.x / 2.0, fs * 0.36)
	draw_string_outline(font, pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
	draw_string(font, pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if full else Color(1, 1, 1, 0.6))
