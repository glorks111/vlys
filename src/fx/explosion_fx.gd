class_name ExplosionFx
extends Node2D
## Genişleyip sönen patlama halkası (yer tutucu efekt).

var radius: float = 80.0
var t: float = 0.0:
	set(v): t = v; queue_redraw()
var _tween: Tween


func on_despawn() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


func play(at: Vector2, r: float) -> void:
	global_position = at
	radius = r
	z_index = 40
	t = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "t", 1.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(Pools.despawn.bind(self))


func _draw() -> void:
	var a := 1.0 - t
	var r := radius * (0.35 + 0.65 * t)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.75, 0.3, 0.45 * a))
	draw_circle(Vector2.ZERO, r * 0.6 * (1.0 - t * 0.5), Color(1.0, 0.95, 0.7, 0.7 * a))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.17, 0.11, 0.18, 0.8 * a), 4.0, true)
