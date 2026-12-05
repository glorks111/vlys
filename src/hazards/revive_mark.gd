class_name ReviveMark
extends Hazard
## Kademe 5: zombinin yeniden kalkacağı yeri gösteren kıpırdayan kan gölü; süre bitince callback çağrılır.

var delay: float = 1.5
var callback: Callable
var _t: float = 0.0


static func spawn(at: Vector2, p_delay: float, p_callback: Callable) -> void:
	var m := ReviveMark.new()
	m.delay = p_delay
	m.callback = p_callback
	Hazard.add(m, at)


func _process(delta: float) -> void:
	_t += delta
	if _t >= delay:
		var cb := callback
		queue_free()
		if cb.is_valid():
			cb.call()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / delay, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 20.0, Color(0.35, 0.05, 0.08, 0.55))
	draw_circle(Vector2.ZERO, 20.0 * k, Color(0.55, 0.1, 0.12, 0.6))
	draw_set_transform(Vector2.ZERO)
	# toprağı tırmalayan el
	var y := 6.0 - 16.0 * k
	draw_line(Vector2(-3, 6), Vector2(-3, y), Color(0.42, 0.55, 0.36), 5.0)
	for i in 3:
		draw_line(Vector2(-3, y), Vector2(-3 + (i - 1) * 4.0, y - 6.0), Color(0.42, 0.55, 0.36), 2.5)
