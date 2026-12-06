class_name RingFx
extends Node2D
## Genişleyen halka (şok dalgası, alev halkası, Tier IV güçleri).

var radius: float = 150.0
var color: Color = Color.WHITE
var _t: float = 0.0
const LIFE := 0.35


static func spawn(at: Vector2, r: float, col: Color) -> void:
	if Game.current == null:
		return
	var f := RingFx.new()
	f.radius = r
	f.color = col
	f.z_index = 5
	Game.current.effects_root.add_child(f)
	f.global_position = at


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var r := radius * (0.3 + 0.7 * sqrt(k))
	draw_circle(Vector2.ZERO, r, Color(color, 0.12 * (1.0 - k)))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(color, 0.9 * (1.0 - k)), 8.0 * (1.0 - k) + 2.0, true)
