class_name ApocalypseButton
extends Button
## Menü butonu: eğik (paralelkenar) koyu metal panel, solda renkli şerit, üst kenarda ışık çizgisi.
## primary: kan kırmızısı gradyan + nabız gibi atan parıltı + kayan parlama. tile: kare kutucuk
## (ortada ikon, altında küçük yazı). Üzerine gelince/dokununca büyür, vurgu rengi yanar, ses çıkar.

enum Icon { NONE, PLAY, CONTINUE, TROPHY, GEAR, EXIT, DAILY, SHELTER, BOOK, RANK, PASS }

const ACCENT := Color("e8412f")
const RUST := Color("8a3a24")

var icon_kind: Icon = Icon.NONE
var accent: Color = ACCENT
var primary: bool = false
var tile: bool = false
var _hover_k: float = 0.0
var min_size: Vector2 = Vector2(440, 76)
var font_px: int = 30
var skew: float = 16.0
var _icon: Control
var _bg: Control
var _label: String = ""
var _t: float = 0.0


static func make(text_value: String, kind: Icon, is_primary: bool = false) -> ApocalypseButton:
	var b := ApocalypseButton.new()
	b.text = text_value
	b.icon_kind = kind
	b.primary = is_primary
	return b


## Kare kutucuk (ikon + altında kısa yazı)
static func make_tile(text_value: String, kind: Icon) -> ApocalypseButton:
	var b := ApocalypseButton.make(text_value, kind)
	b.tile = true
	b.min_size = Vector2(112, 104)
	b.font_px = 15
	b.skew = 0.0
	return b


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = min_size
	add_theme_font_override("font", UiFonts.spaced(UiFonts.UI, 3 if not tile else 1))
	add_theme_font_size_override("font_size", font_px)
	add_theme_color_override("font_color", Color("efe6dc"))
	add_theme_color_override("font_hover_color", Color.WHITE)
	add_theme_color_override("font_pressed_color", Color.WHITE)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	add_theme_constant_override("outline_size", 6)
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 64 if not tile else 0
		e.content_margin_right = 20 if not tile else 0
		add_theme_stylebox_override(st, e)
	if tile:   # yazıyı ikon katmanı çizer (ikonun altına)
		_label = text
		text = ""
	_bg = Control.new()
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.show_behind_parent = true
	_bg.draw.connect(_draw_bg)
	add_child(_bg)
	_icon = Control.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.draw.connect(_draw_icon_layer)
	add_child(_icon)
	resized.connect(_layout)
	_layout()
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	button_down.connect(func() -> void: _tween_scale(0.96))
	button_up.connect(func() -> void: _tween_scale(1.04 if is_hovered() else 1.0))
	pressed.connect(func() -> void:
		UiSound.click()
		Settings.vibrate(15))
	set_process(primary)


func _process(delta: float) -> void:
	_t += delta
	_bg.queue_redraw()


func _layout() -> void:
	pivot_offset = size * 0.5
	_bg.position = Vector2.ZERO
	_bg.size = size
	if tile:
		_icon.position = Vector2.ZERO
		_icon.size = size
	else:
		_icon.position = Vector2(skew + 14.0, (size.y - 56) * 0.5)
		_icon.size = Vector2(56, 56)
	_bg.queue_redraw()
	_icon.queue_redraw()


func _panel_points(grow: float = 0.0) -> PackedVector2Array:
	var w := size.x
	var h := size.y
	var k := skew
	return PackedVector2Array([Vector2(k - grow, -grow), Vector2(w + grow, -grow), Vector2(w - k + grow, h + grow), Vector2(-grow, h + grow)])


func _draw_bg() -> void:
	var w := size.x
	var h := size.y
	var hk := _hover_k
	var pressed_now := is_pressed() or button_pressed
	# dış parıltı / gölge
	if primary:
		var pulse := 0.6 + 0.4 * sin(_t * 2.6)
		for i in 4:
			_bg.draw_colored_polygon(_panel_points(4.0 + i * 5.0), Color(0.95, 0.15, 0.08, (0.07 + 0.05 * hk) * pulse))
	elif hk > 0.0:
		for i in 3:
			_bg.draw_colored_polygon(_panel_points(3.0 + i * 4.0), Color(accent, 0.08 * hk))
	var sh := _panel_points()
	for i in sh.size():
		sh[i] += Vector2(4, 6)
	_bg.draw_colored_polygon(sh, Color(0, 0, 0, 0.45))
	# gövde: dikey gradyan
	var top: Color
	var bot: Color
	if primary:
		top = Color("e04030").lerp(Color("ff5a40"), hk)
		bot = Color("6e0d0c")
	else:
		top = Color("2c2a2f").lerp(Color("3a3236"), hk)
		bot = Color("111013")
	if pressed_now:
		top = top.darkened(0.25)
		bot = bot.darkened(0.25)
	var pts := _panel_points()
	var a := 0.94 if not primary else 1.0
	_bg.draw_polygon(pts, PackedColorArray([Color(top, a), Color(top, a), Color(bot, a), Color(bot, a)]))
	# ince yatay fırçalanmış metal çizgileri
	for i in int(h / 6.0):
		var y := 3.0 + i * 6.0
		var x0 := skew * (1.0 - y / h)
		_bg.draw_line(Vector2(x0 + 2, y), Vector2(x0 + w - skew - 2, y), Color(1, 1, 1, 0.025), 1.0)
	# üst kenar ışığı
	_bg.draw_line(Vector2(skew + 3, 2), Vector2(w - 3, 2), Color(1, 1, 1, 0.22 if primary else 0.12), 2.0)
	# kayan parlama (birincil buton)
	if primary:
		var sx := fmod(_t * 0.45, 1.6) * (w + 200.0) - 200.0
		var band := PackedVector2Array([Vector2(sx, 0), Vector2(sx + 60, 0), Vector2(sx + 30, h), Vector2(sx - 30, h)])
		var clipped := Geometry2D.intersect_polygons(band, pts)
		for poly in clipped:
			_bg.draw_colored_polygon(poly, Color(1, 0.9, 0.8, 0.13))
	# sol vurgu şeridi
	if not tile:
		var sw := 7.0 + 3.0 * hk
		var strip := PackedVector2Array([Vector2(skew, 0), Vector2(skew + sw, 0), Vector2(sw, h), Vector2(0, h)])
		_bg.draw_colored_polygon(strip, Color("ffd2c0") if primary else accent.darkened(0.15 * (1.0 - hk)))
	# kenar çizgisi
	var border := Color(accent, 0.55 + 0.45 * hk) if not primary else Color("ff8a6a").lerp(Color.WHITE, hk * 0.5)
	if not primary and hk == 0.0:
		border = Color("4a2a26")
	var closed := pts.duplicate()
	closed.append(pts[0])
	_bg.draw_polyline(closed, border, 2.0, true)
	# kutucukta köşe perçinleri
	if tile:
		for c in [Vector2(7, 7), Vector2(w - 7, 7), Vector2(7, h - 7), Vector2(w - 7, h - 7)]:
			_bg.draw_circle(c, 2.2, Color(1, 1, 1, 0.18))


func _draw_icon_layer() -> void:
	if tile:
		var c := Vector2(size.x * 0.5 - 28.0, size.y * 0.40 - 28.0)
		_icon.draw_set_transform(c)
		_draw_icon()
		_icon.draw_set_transform(Vector2.ZERO)
		var f: Font = UiFonts.spaced(UiFonts.UI, 1)
		var fs := font_px
		var tw := f.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > size.x - 10.0:
			fs = maxi(10, int(fs * (size.x - 10.0) / tw))
			tw = f.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2((size.x - tw) * 0.5, size.y - 13.0)
		_icon.draw_string_outline(f, p, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.85))
		_icon.draw_string(f, p, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("e8ddd0").lerp(Color.WHITE, _hover_k))
	else:
		_draw_icon()


func _on_hover(on: bool) -> void:
	if disabled:
		return
	if on:
		UiSound.hover()
	_tween_scale(1.04 if on else 1.0)
	var tw := create_tween()
	tw.tween_method(_set_hover_k, _hover_k, 1.0 if on else 0.0, 0.15)


func _set_hover_k(v: float) -> void:
	_hover_k = v
	_icon.queue_redraw()
	_bg.queue_redraw()


func _tween_scale(target: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * target, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_icon() -> void:
	var c := Vector2(28, 28)
	var col := Color("e2d8cc").lerp(Color.WHITE if primary else Color("ff7a5a"), _hover_k)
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
			_icon.draw_circle(c, 5.0, Color("1a181b"))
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
		Icon.RANK:   # podyum (sıralama)
			_icon.draw_rect(Rect2(c + Vector2(-6, -8), Vector2(12, 22)), col)
			_icon.draw_rect(Rect2(c + Vector2(-17, -1), Vector2(11, 15)), col.darkened(0.15))
			_icon.draw_rect(Rect2(c + Vector2(6, 3), Vector2(11, 11)), col.darkened(0.3))
			_poly(PackedVector2Array([c + Vector2(0, -19), c + Vector2(3, -13), c + Vector2(-3, -13)]), accent, ol)
		Icon.PASS:   # bilet (kenarları çentikli) + yıldız
			_poly(PackedVector2Array([c + Vector2(-17, -11), c + Vector2(17, -11), c + Vector2(17, -4), c + Vector2(13, 0),
				c + Vector2(17, 4), c + Vector2(17, 11), c + Vector2(-17, 11), c + Vector2(-17, 4), c + Vector2(-13, 0),
				c + Vector2(-17, -4)]), col, ol)
			var star := PackedVector2Array()
			for i in 10:
				star.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * (7.0 if i % 2 == 0 else 3.0))
			_icon.draw_colored_polygon(star, accent.darkened(0.1))
		Icon.EXIT:
			_icon.draw_rect(Rect2(c + Vector2(-14, -15), Vector2(16, 30)), col, false, 3.5)
			_icon.draw_line(c + Vector2(-2, 0), c + Vector2(16, 0), col, 4.0)
			_poly(PackedVector2Array([c + Vector2(10, -7), c + Vector2(18, 0), c + Vector2(10, 7)]), col, ol)


func _poly(pts: PackedVector2Array, col: Color, ol: Color) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	_icon.draw_polyline(closed, ol, 5.0, true)
	_icon.draw_colored_polygon(pts, col)
