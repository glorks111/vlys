class_name CritSpark
extends Node2D
## Kritik vuruş kıvılcımı: kısa ömürlü sarı-beyaz yıldız patlaması.

static var alive: int = 0
const MAX_ALIVE := 24

var _t: float = 0.0
var _rays: PackedFloat32Array = PackedFloat32Array()


static func spawn(parent: Node, at: Vector2) -> void:
	if alive >= MAX_ALIVE:
		return
	var s := CritSpark.new()
	s.global_position = at
	s.z_index = 6
	s.rotation = randf() * TAU
	for i in 6:
		s._rays.append(randf_range(18.0, 34.0))
	parent.add_child(s)


func _enter_tree() -> void:
	alive += 1


func _exit_tree() -> void:
	alive -= 1


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.22:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / 0.22
	var a := 1.0 - k
	for i in _rays.size():
		var dir := Vector2.from_angle(TAU * i / _rays.size())
		var l := _rays[i] * (0.4 + k)
		draw_line(dir * l * 0.3, dir * l, Color(1, 0.95, 0.5, a), 3.0 * a + 1.0, true)
	draw_circle(Vector2.ZERO, 9.0 * (1.0 - k * 0.5), Color(1, 1, 0.85, a * 0.8))
