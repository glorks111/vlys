class_name DamageNumber
extends Node2D
## Havuzlanan uçan hasar sayısı. Kritikler daha büyük ve sarı.

var _text: String = ""
var _crit: bool = false
var _color: Color = Color.WHITE
var _size: int = 22
var _tween: Tween


func on_spawn() -> void:
	Fx._number_spawned()


func on_despawn() -> void:
	Fx._number_freed()
	if _tween and _tween.is_valid():
		_tween.kill()


func show_number(at: Vector2, amount: int, is_crit: bool) -> void:
	show_text(at, str(amount), Color("ffd84a") if is_crit else Color.WHITE, is_crit)


func show_text(at: Vector2, text: String, color: Color, big: bool = false) -> void:
	_text = text
	_crit = big
	_color = color
	_size = 26 if big else 22
	var is_crit := big
	global_position = at + Vector2(randf_range(-10, 10), -20)
	z_index = 50
	modulate.a = 1.0
	scale = Vector2.ONE * (1.5 if is_crit else 0.6)
	queue_redraw()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * (1.25 if is_crit else 1.0), 0.08)
	_tween.parallel().tween_property(self, "position:y", position.y - 46.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2).set_delay(0.38)
	_tween.tween_callback(Pools.despawn.bind(self))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x
	var pos := Vector2(-w * 0.5, 0)
	draw_string_outline(font, pos, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, 7, Color("2b1d2e"))
	draw_string(font, pos, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, _color)
