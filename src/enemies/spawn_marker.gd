class_name SpawnMarker
extends Node2D
## Düşmanın doğacağı yeri önceden gösteren kırmızı X (havuzlu).

var _t: float = 0.0


func on_spawn() -> void:
	_t = 0.0
	z_index = 0   # zeminin (Arena, z=0) üstünde; sahne sırası aktörlerin altında tutar


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(_t * 18.0)
	var s := 16.0 * (0.8 + 0.2 * minf(_t * 4.0, 1.0))
	var red := Color(1.0, 0.22, 0.25, pulse)
	var dark := Color(0.17, 0.11, 0.18, 0.8 * pulse)
	for a in [Vector2(-s, -s), Vector2(-s, s)]:
		draw_line(a, -a, dark, 11.0, true)
	for a in [Vector2(-s, -s), Vector2(-s, s)]:
		draw_line(a, -a, red, 6.0, true)
