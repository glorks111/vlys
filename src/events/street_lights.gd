class_name StreetLights
extends Node2D
## Sokak lambaları (orman: kamp fenerleri). Elektrik kesintisinde etraflarına güvenli ışık halkası düşer:
## ışığa giren zombiler yavaşlar.

const SAFE_RADIUS := 230.0

var points: Array[Vector2] = []
var forest: bool = false
var outage: bool = false
var _t: float = 0.0


func _ready() -> void:
	z_index = 2


func _process(delta: float) -> void:
	_t += delta
	if outage:
		queue_redraw()


func is_lit(pos: Vector2) -> bool:
	if not outage:
		return false
	for p in points:
		if p.distance_to(pos) < SAFE_RADIUS * 0.8:
			return true
	return false


func _draw() -> void:
	for p in points:
		if outage:
			var k := 0.85 + 0.15 * sin(_t * 9.0 + p.x)
			draw_circle(p, SAFE_RADIUS * 0.8, Color(1, 0.85, 0.45, 0.07 * k))
			draw_arc(p, SAFE_RADIUS * 0.8, 0.0, TAU, 48, Color(1, 0.85, 0.45, 0.22 * k), 3.0, true)
		draw_set_transform(p + Vector2(6, 8), 0.0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.4))
		draw_set_transform(Vector2.ZERO)
		if forest:   # fener direği
			draw_rect(Rect2(p.x - 4, p.y - 60, 8, 60), Color("4a3220"))
			draw_rect(Rect2(p.x - 10, p.y - 76, 20, 18), Color("2a2a2a"))
			draw_rect(Rect2(p.x - 7, p.y - 73, 14, 12), Color(1, 0.8, 0.4, 0.9 if outage else 0.35))
		else:
			draw_rect(Rect2(p.x - 4, p.y - 96, 8, 96), Color("3a3d42"))
			draw_rect(Rect2(p.x - 4, p.y - 96, 30, 6), Color("3a3d42"))
			draw_circle(Vector2(p.x + 26, p.y - 90), 8.0, Color(1, 0.9, 0.6, 0.95 if outage else 0.4))
