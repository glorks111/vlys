class_name TitleLogo
extends Control
## Oyun logosu: "DEADWAVE" — Anton yazı tipi, metalik kırmızı gradyan dolgu (logo_fill.gdshader),
## koyu kalın kontur, yumuşak gölge ve hafif nabız gibi atan kızıl parıltı; altında harf aralıklı alt başlık.

const FILL_SHADER := preload("res://src/ui/main_menu/logo_fill.gdshader")

@export var title: String = "DEADWAVE"
@export var subtitle: String = "ZOMBIE ARENA"
@export var font_size: int = 132

var _t: float = 0.0
var _fs: int = 132
var _fill: Control
var _sub_font: FontVariation


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, font_size * 1.32)
	_sub_font = UiFonts.spaced(UiFonts.UI, 9)
	_fill = Control.new()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = FILL_SHADER
	_fill.material = m
	_fill.draw.connect(_draw_fill)
	add_child(_fill)
	resized.connect(_fill.queue_redraw)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()   # yalnızca parıltı/gölge katmanı; dolgu düğümü sabit


func _metrics() -> Dictionary:
	var font: Font = UiFonts.TITLE
	var fs := font_size
	var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if size.x > 0.0 and w > size.x * 0.96:
		fs = maxi(36, int(fs * size.x * 0.96 / w))
		w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := fs * 0.98
	return {"fs": fs, "pos": Vector2((size.x - w) * 0.5, base), "w": w}


func _draw() -> void:
	var m := _metrics()
	var fs: int = m["fs"]
	var pos: Vector2 = m["pos"]
	var font: Font = UiFonts.TITLE
	var pulse := 0.75 + 0.25 * sin(_t * 1.8)
	# kızıl parıltı (geniş, yumuşak)
	for g in 3:
		draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 30 + g * 22, Color(0.85, 0.08, 0.05, 0.07 * pulse))
	# derin gölge
	draw_string_outline(font, pos + Vector2(5, 9), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, Color(0, 0, 0, 0.75))
	draw_string(font, pos + Vector2(5, 9), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.75))
	# kalın koyu kontur + ince iç kontur (metal kenar)
	draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color("0d0708"))
	draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color("3a0d0c"))
	# alt başlık: harf aralıklı kemik rengi, iki yanında kırmızı çizgi
	var sfs := maxi(16, int(fs * 0.19))
	var sw := _sub_font.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
	var sp := Vector2((size.x - sw) * 0.5, pos.y + fs * 0.3)
	draw_string_outline(_sub_font, sp, subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, 6, Color(0, 0, 0, 0.8))
	draw_string(_sub_font, sp, subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color("e2d6c6"))
	var ly := sp.y - sfs * 0.36
	var lw := minf(m["w"] * 0.22, 150.0)
	draw_rect(Rect2(sp.x - 18.0 - lw, ly - 1.5, lw, 3), Color("b3261e"))
	draw_rect(Rect2(sp.x + sw + 18.0 - 9.0, ly - 1.5, lw, 3), Color("b3261e"))


func _draw_fill() -> void:
	var m := _metrics()
	var fs: int = m["fs"]
	var pos: Vector2 = m["pos"]
	var mat := _fill.material as ShaderMaterial
	mat.set_shader_parameter("y0", pos.y - fs * 0.74)
	mat.set_shader_parameter("y1", pos.y + fs * 0.02)
	_fill.draw_string(UiFonts.TITLE, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
