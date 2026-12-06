class_name ApocalypseButton
extends Button
## Ana menü butonu: koyu metal panel, pas kenar, solda ikon. Üzerine gelince/dokununca
## hafif büyür, zehir yeşili vurgu yanar ve ses çıkar. Parmakla rahat basılacak büyüklükte.

enum Icon { NONE, PLAY, CONTINUE, TROPHY, GEAR, EXIT, DAILY, SHELTER, BOOK }

const ACCENT := Color("8fe03a")
const RUST := Color("8a3a24")

var icon_kind: Icon = Icon.NONE
var accent: Color = ACCENT
var _hover_k: float = 0.0
var min_size: Vector2 = Vector2(440, 76)
var font_px: int = 30
var _icon: Control


static func make(text_value: String, kind: Icon, primary: bool = false) -> ApocalypseButton:
	var b := ApocalypseButton.new()
	b.text = text_value
	b.icon_kind = kind
	if primary:
		b.accent = Color("ff5a3c")
	return b


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = min_size
	add_theme_font_size_override("font_size", font_px)
	add_theme_color_override("font_color", Color("e8e2da"))
	add_theme_color_override("font_hover_color", Color.WHITE)
	add_theme_color_override("font_pressed_color", accent)
	add_theme_color_override("font_outline_color", Color("140e10"))
	add_theme_constant_override("outline_size", 8)
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_stylebox_override("normal", _style(false))
	add_theme_stylebox_override("hover", _style(true))
	add_theme_stylebox_override("pressed", _style(true, true))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_icon = Control.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.custom_minimum_size = Vector2(56, 56)
	_icon.draw.connect(_draw_icon)
	add_child(_icon)
	resized.connect(_layout)
	_layout()
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	button_down.connect(func() -> void: _tween_scale(0.97))
	button_up.connect(func() -> void: _tween_scale(1.05 if is_hovered() else 1.0))
	pressed.connect(func() -> void:
		UiSound.click()
		Settings.vibrate(15))


func _layout() -> void:
	pivot_offset = size * 0.5
	_icon.position = Vector2(18, (size.y - 56) * 0.5)
	_icon.size = Vector2(56, 56)


func _style(hover: bool, pressed_state: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("1e1c1f") if not hover else Color("2a2629")
	if pressed_state:
		s.bg_color = Color("141214")
	s.border_color = accent if hover else RUST
	s.set_border_width_all(3)
	s.border_width_left = 10 if hover else 6
	s.set_corner_radius_all(6)
	s.corner_radius_top_left = 2
	s.corner_radius_bottom_right = 2
	s.shadow_color = Color(accent, 0.35) if hover else Color(0, 0, 0, 0.5)
	s.shadow_size = 12 if hover else 6
	s.content_margin_left = 70
	s.content_margin_right = 24
	return s


func _on_hover(on: bool) -> void:
	if disabled:
		return
	if on:
		UiSound.hover()
	_tween_scale(1.05 if on else 1.0)
	var tw := create_tween()
	tw.tween_method(_set_hover_k, _hover_k, 1.0 if on else 0.0, 0.15)


func _set_hover_k(v: float) -> void:
	_hover_k = v
	_icon.queue_redraw()


func _tween_scale(target: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * target, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_icon() -> void:
	var c := Vector2(28, 28)
	var col := Color("cfc8c0").lerp(accent, _hover_k)
	var ol := Color("140e10")
	match icon_kind:
		Icon.PLAY:
			var tri := PackedVector2Array([c + Vector2(-9, -13), c + Vector2(14, 0), c + Vector2(-9, 13)])
			_poly(tri, col, ol)
		Icon.CONTINUE:
			_poly(PackedVector2Array([c + Vector2(-14, -11), c + Vector2(2, 0), c + Vector2(-14, 11)]), col, ol)
			_poly(PackedVector2Array([c + Vector2(0, -11), c + Vector2(16, 0), c + Vector2(0, 11)]), col, ol)
		Icon.TROPHY:
			_icon.draw_rect(Rect2(c + Vector2(-5, 6), Vector2(10, 7)), ol)
			_icon.draw_rect(Rect2(c + Vector2(-11, 12), Vector2(22, 5)), col)
			_poly(PackedVector2Array([c + Vector2(-13, -14), c + Vector2(13, -14), c + Vector2(9, 2), c + Vector2(0, 7), c + Vector2(-9, 2)]), col, ol)
			_icon.draw_arc(c + Vector2(-13, -7), 6.0, PI * 0.5, PI * 1.5, 8, col, 3.0)
			_icon.draw_arc(c + Vector2(13, -7), 6.0, -PI * 0.5, PI * 0.5, 8, col, 3.0)
		Icon.GEAR:
			for i in 8:
				var a := TAU * i / 8.0 + _hover_k * 0.6
				_icon.draw_line(c + Vector2.from_angle(a) * 9.0, c + Vector2.from_angle(a) * 17.0, col, 6.0)
			_icon.draw_circle(c, 12.0, col)
			_icon.draw_circle(c, 5.0, Color("1e1c1f"))
		Icon.DAILY:   # takvim
			_icon.draw_rect(Rect2(c + Vector2(-14, -12), Vector2(28, 26)), col)
			_icon.draw_rect(Rect2(c + Vector2(-14, -12), Vector2(28, 8)), accent.darkened(0.2))
			for k in 2:
				_icon.draw_line(c + Vector2(-7 + k * 14, -17), c + Vector2(-7 + k * 14, -8), ol, 3.0)
			_icon.draw_rect(Rect2(c + Vector2(-4, 0), Vector2(8, 8)), ol)
		Icon.SHELTER:   # ev / sığınak
			_poly(PackedVector2Array([c + Vector2(-16, -2), c + Vector2(0, -16), c + Vector2(16, -2)]), col, ol)
			_icon.draw_rect(Rect2(c + Vector2(-11, -2), Vector2(22, 17)), col)
			_icon.draw_rect(Rect2(c + Vector2(-4, 5), Vector2(8, 10)), ol)
		Icon.BOOK:   # kod defteri
			_poly(PackedVector2Array([c + Vector2(-15, -13), c + Vector2(-1, -10), c + Vector2(-1, 15), c + Vector2(-15, 12)]), col, ol)
			_poly(PackedVector2Array([c + Vector2(1, -10), c + Vector2(15, -13), c + Vector2(15, 12), c + Vector2(1, 15)]), col, ol)
			_icon.draw_circle(c + Vector2(-8, 0), 3.0, accent.darkened(0.2))
		Icon.EXIT:
			_icon.draw_rect(Rect2(c + Vector2(-14, -15), Vector2(16, 30)), col, false, 3.5)
			_icon.draw_line(c + Vector2(-2, 0), c + Vector2(16, 0), col, 4.0)
			_poly(PackedVector2Array([c + Vector2(10, -7), c + Vector2(18, 0), c + Vector2(10, 7)]), col, ol)


func _poly(pts: PackedVector2Array, col: Color, ol: Color) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	_icon.draw_polyline(closed, ol, 5.0, true)
	_icon.draw_colored_polygon(pts, col)
