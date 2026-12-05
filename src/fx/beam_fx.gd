class_name BeamFx
extends Node2D
## Lazer ışını efekti: kısa süre görünüp söner. Sayısı az olduğu için havuzlanmaz.

const DURATION := 0.14

var _a: Vector2
var _b: Vector2
var _color: Color
var _t: float = 0.0


static func spawn(from: Vector2, to: Vector2, color: Color) -> void:
	if Game.current == null:
		return
	var fx := BeamFx.new()
	fx._a = from
	fx._b = to
	fx._color = color
	fx.z_index = 7
	Game.current.effects_root.add_child(fx)


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := 1.0 - _t / DURATION
	draw_line(_a, _b, Color(_color, 0.45 * k), 16.0 * k + 2.0, true)
	draw_line(_a, _b, Color(1, 1, 1, 0.95 * k), 5.0 * k + 1.0, true)
