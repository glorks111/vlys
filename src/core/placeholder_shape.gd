@tool
class_name PlaceholderShape
extends Node2D
## Kalın dış çizgili, sevimli yer tutucu şekil.
## Oyuncu/düşman/mermi sahnelerinde "Visual" adlı düğüm olarak kullanılır.
## İleride Sprite2D (+ assets/shaders/hit_flash.gdshader) ile değiştirmek için aynı arayüzü koruyun:
##   set_flash(amount: float)   -> 0..1 beyaz yanıp sönme
##   hit_flash()                -> kısa vuruş efekti
##   set_facing(dir_x: float)   -> sola/sağa bakma

enum Shape { CIRCLE, SQUARE, TRIANGLE, DIAMOND, HEXAGON }

@export var shape: Shape = Shape.CIRCLE:
	set(v): shape = v; queue_redraw()
@export var radius: float = 24.0:
	set(v): radius = v; queue_redraw()
@export var fill_color: Color = Color("ffcf4a"):
	set(v): fill_color = v; queue_redraw()
@export var outline_color: Color = Color("2b1d2e"):
	set(v): outline_color = v; queue_redraw()
@export var outline_width: float = 5.0:
	set(v): outline_width = v; queue_redraw()
@export var draw_shadow: bool = true:
	set(v): draw_shadow = v; queue_redraw()
@export var draw_face: bool = false:
	set(v): draw_face = v; queue_redraw()

var flash: float = 0.0:
	set(v): flash = clampf(v, 0.0, 1.0); queue_redraw()
var facing: float = 1.0:
	set(v): facing = signf(v) if v != 0.0 else facing; queue_redraw()

var _flash_tween: Tween


func set_flash(amount: float) -> void:
	flash = amount


func set_facing(dir_x: float) -> void:
	if dir_x != 0.0 and signf(dir_x) != facing:
		facing = dir_x


func hit_flash(duration: float = 0.12) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	flash = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "flash", 0.0, duration)


func _draw() -> void:
	if draw_shadow:
		draw_set_transform(Vector2(0, radius * 0.85), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, radius * 0.95, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var fill := fill_color.lerp(Color.WHITE, flash)
	if shape == Shape.CIRCLE:
		draw_circle(Vector2.ZERO, radius + outline_width * 0.5, outline_color)
		draw_circle(Vector2.ZERO, radius - outline_width * 0.5, fill)
	else:
		var pts := _polygon_points()
		draw_colored_polygon(pts, fill)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, outline_color, outline_width, true)
		for p in pts:   # köşeleri yuvarlat
			draw_circle(p, outline_width * 0.5, outline_color)

	if draw_face:
		_draw_face()


func _polygon_points() -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		Shape.SQUARE:
			var r := radius * 0.9
			pts = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)])
		Shape.TRIANGLE:
			for i in 3:
				pts.append(Vector2.from_angle(-PI / 2.0 + TAU * i / 3.0) * radius * 1.15)
		Shape.DIAMOND:
			pts = PackedVector2Array([Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius), Vector2(-radius, 0)])
		Shape.HEXAGON:
			for i in 6:
				pts.append(Vector2.from_angle(TAU * i / 6.0) * radius)
	return pts


func _draw_face() -> void:
	var eye_y := -radius * 0.15
	var eye_dx := radius * 0.32
	var eye_r := maxf(radius * 0.14, 2.0)
	var shift := facing * radius * 0.12
	for sx in [-1.0, 1.0]:
		var c := Vector2(sx * eye_dx + shift, eye_y)
		draw_circle(c, eye_r, outline_color)
		draw_circle(c + Vector2(eye_r * 0.3, -eye_r * 0.35), eye_r * 0.35, Color.WHITE)
