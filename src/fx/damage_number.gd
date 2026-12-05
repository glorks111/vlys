class_name DamageNumber
extends Node2D
## Havuzlanan uçan hasar sayısı. Kritikler daha büyük ve sarı.

var _text: String = ""
var _crit: bool = false
var _tween: Tween


func on_spawn() -> void:
	Fx._number_spawned()


func on_despawn() -> void:
	Fx._number_freed()
	if _tween and _tween.is_valid():
		_tween.kill()


func show_number(at: Vector2, amount: int, is_crit: bool) -> void:
	_text = str(amount)
	_crit = is_crit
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
	var size := 26 if _crit else 22
	var color := Color("ffd84a") if _crit else Color.WHITE
	var w := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(-w * 0.5, 0)
	draw_string_outline(font, pos, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color("2b1d2e"))
	draw_string(font, pos, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
