class_name EventArrow
extends Control
## Ekran dışındaki olay hedefine (ikmal, yaralı, fişek) ekran kenarında yön oku.

var target: Node2D
var color: Color = Color.WHITE
var _t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if target != null and not is_instance_valid(target):
		target = null
	queue_redraw()


func _draw() -> void:
	if target == null:
		return
	var sp := target.get_global_transform_with_canvas().origin
	var r := Rect2(Vector2.ZERO, size).grow(-60.0)
	if r.has_point(sp):
		return
	var c := size / 2.0
	var dir := (sp - c).normalized()
	# ekran kenarına kadar uzat
	var tx := (r.size.x / 2.0) / maxf(absf(dir.x), 0.001)
	var ty := (r.size.y / 2.0) / maxf(absf(dir.y), 0.001)
	var p := c + dir * minf(tx, ty)
	var k := 1.0 + 0.12 * sin(_t * 8.0)
	var pts := PackedVector2Array([p + dir * 26.0 * k, p + dir.orthogonal() * 16.0 * k - dir * 10.0, p - dir.orthogonal() * 16.0 * k - dir * 10.0])
	draw_circle(p, 24.0, Color(0, 0, 0, 0.55))
	draw_colored_polygon(pts, color)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, 0.8), 2.0, true)
