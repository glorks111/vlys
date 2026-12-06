class_name TitleLogo
extends Control
## Kıyamet tarzı oyun logosu: "DEADWAVE" — yıpranmış harfler (kazıntılar, çatlaklar),
## pas kırmızısı dolgu, zehir yeşili parıltı, harflerden damlayan kan; altında alt başlık.

@export var title: String = "DEADWAVE"
@export var subtitle: String = "ZOMBIE ARENA"
@export var font_size: int = 132

var _t: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	custom_minimum_size = Vector2(0, font_size * 1.35 + 40)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var fs := font_size
	var letters := title.length()
	# Uzun başlık dar ekrana (dik telefon) sığsın: genişliğe göre küçült
	var raw := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 1.08 + 40.0
	if size.x > 0.0 and raw > size.x * 0.94:
		fs = maxi(40, int(fs * size.x * 0.94 / raw))
	var spacing := fs * 0.08
	var widths: Array[float] = []
	var total := 0.0
	for i in letters:
		var w := _font.get_string_size(title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		widths.append(w)
		total += w + (spacing if i < letters - 1 else 0.0)
	var x := (size.x - total) * 0.5
	var base := fs * 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var glow := 0.55 + 0.25 * sin(_t * 2.2) + 0.08 * sin(_t * 13.0)
	for i in letters:
		var ch := title[i]
		var tilt := rng.randf_range(-0.06, 0.06)
		var dy := rng.randf_range(-6.0, 6.0)
		var pos := Vector2(x, base + dy)
		draw_set_transform(pos + Vector2(widths[i] * 0.5, -fs * 0.35), tilt, Vector2.ONE)
		var o := Vector2(-widths[i] * 0.5, fs * 0.35)
		# zehirli parıltı (katmanlı)
		for g in 3:
			draw_string_outline(_font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 26 + g * 14, Color(0.45, 0.9, 0.2, 0.05 * glow))
		# gölge + kalın kontur
		draw_string_outline(_font, o + Vector2(6, 8), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 18, Color(0, 0, 0, 0.6))
		draw_string_outline(_font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, Color("140e10"))
		# pas kırmızısı dolgu + üstte açık şerit
		draw_string(_font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("9c2f22"))
		draw_string(_font, o + Vector2(0, -3), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.85, 0.45, 0.3, 0.25))
		# yıpranma: harf üstünde koyu kazıntılar ve çatlaklar
		var top := o + Vector2(0, -fs * 0.72)
		for k in 4:
			var a := top + Vector2(rng.randf_range(0.0, widths[i]), rng.randf_range(0.0, fs * 0.7))
			var b := a + Vector2(rng.randf_range(-22.0, 22.0), rng.randf_range(4.0, 20.0))
			draw_line(a, b, Color("140e10"), rng.randf_range(2.0, 4.0), true)
		for k in 3:
			draw_circle(top + Vector2(rng.randf_range(0.0, widths[i]), rng.randf_range(0.0, fs * 0.7)), rng.randf_range(2.0, 5.0), Color("140e10"))
		# kan damlaları (yavaşça uzar)
		for k in 2:
			var dx := rng.randf_range(widths[i] * 0.15, widths[i] * 0.85)
			var drip := rng.randf_range(10.0, 34.0) * (0.75 + 0.25 * sin(_t * 0.6 + i * 1.7 + k))
			var start := o + Vector2(dx, rng.randf_range(-6.0, 0.0))
			draw_line(start, start + Vector2(0, drip), Color("6e1414"), 5.0, true)
			draw_circle(start + Vector2(0, drip), 4.2, Color("6e1414"))
		draw_set_transform(Vector2.ZERO)
		x += widths[i] + spacing
	# alt başlık: harf aralıklı, zehir yeşili, iki yanda çizgi
	var sfs := maxi(18, int(fs * 0.2))
	var chars: PackedStringArray = []
	for i in subtitle.length():
		chars.append(subtitle[i])
	var sub := " ".join(chars)
	var sw := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
	var sp := Vector2((size.x - sw) * 0.5, base + fs * 0.42)
	draw_string_outline(_font, sp, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, 6, Color("140e10"))
	draw_string(_font, sp, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color("a6e05a"))
	var ly := sp.y - sfs * 0.35
	draw_line(Vector2(sp.x - 90, ly), Vector2(sp.x - 18, ly), Color(0.65, 0.88, 0.35, 0.6), 2.0)
	draw_line(Vector2(sp.x + sw + 18, ly), Vector2(sp.x + sw + 90, ly), Color(0.65, 0.88, 0.35, 0.6), 2.0)
