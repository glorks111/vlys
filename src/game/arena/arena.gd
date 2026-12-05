@tool
class_name Arena
extends Node2D
## Kapalı kare arena. Zemini çizer, dört kenara duvar çarpışması kurar,
## doğma noktası / sınır hesapları için yardımcı fonksiyonlar sunar.
## Arena (0,0) köşesinden size'a kadar uzanır.

@export var size: Vector2 = Vector2(1800, 1800):
	set(v): size = v; queue_redraw()
@export var tile_size: float = 120.0:
	set(v): tile_size = maxf(v, 16.0); queue_redraw()
@export var floor_color_a: Color = Color("7cc48f"):
	set(v): floor_color_a = v; queue_redraw()
@export var floor_color_b: Color = Color("72ba86"):
	set(v): floor_color_b = v; queue_redraw()
@export var border_color: Color = Color("2b1d2e"):
	set(v): border_color = v; queue_redraw()
@export var border_width: float = 24.0:
	set(v): border_width = v; queue_redraw()

const WALL_THICKNESS := 200.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		_build_walls()


func get_rect() -> Rect2:
	return Rect2(global_position, size)


func get_center() -> Vector2:
	return global_position + size * 0.5


## Noktayı arenanın içine (kenardan margin kadar içeri) sıkıştırır.
func clamp_inside(point: Vector2, margin: float = 0.0) -> Vector2:
	var r := get_rect().grow(-margin)
	return point.clamp(r.position, r.end)


func random_point_inside(rng: RandomNumberGenerator, margin: float = 60.0) -> Vector2:
	var r := get_rect().grow(-margin)
	return Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))


## Kenarlara yakın bir bantta rastgele nokta (düşman doğma noktaları için).
## avoid_point'e min_distance'tan yakın noktalar elenir (oyuncunun dibinde doğmasın).
func random_edge_point(rng: RandomNumberGenerator, avoid_point: Vector2, min_distance: float = 350.0,
		margin: float = 60.0, band: float = 260.0) -> Vector2:
	var r := get_rect().grow(-margin)
	var p := Vector2.ZERO
	for _attempt in 12:
		var side := rng.randi_range(0, 3)
		var t := rng.randf()
		var depth := rng.randf_range(0.0, band)
		match side:
			0: p = Vector2(lerpf(r.position.x, r.end.x, t), r.position.y + depth)  # üst
			1: p = Vector2(lerpf(r.position.x, r.end.x, t), r.end.y - depth)       # alt
			2: p = Vector2(r.position.x + depth, lerpf(r.position.y, r.end.y, t))  # sol
			_: p = Vector2(r.end.x - depth, lerpf(r.position.y, r.end.y, t))       # sağ
		if p.distance_to(avoid_point) >= min_distance:
			return p
	return p


func _draw() -> void:
	# Damalı zemin (yalnızca bir kez çizilir, sonra önbellekten gelir)
	var cols := ceili(size.x / tile_size)
	var rows := ceili(size.y / tile_size)
	draw_rect(Rect2(Vector2.ZERO, size), floor_color_a)
	for y in rows:
		for x in cols:
			if (x + y) % 2 == 1:
				var tile := Rect2(Vector2(x, y) * tile_size, Vector2(tile_size, tile_size))
				draw_rect(tile.intersection(Rect2(Vector2.ZERO, size)), floor_color_b)
	# Kalın dış çizgi
	var half := border_width * 0.5
	draw_rect(Rect2(Vector2(-half, -half), size + Vector2(border_width, border_width)), border_color, false, border_width)


func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "Walls"
	body.collision_layer = GameConst.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	var t := WALL_THICKNESS
	var rects := [
		Rect2(-t, -t, size.x + t * 2.0, t),  # üst
		Rect2(-t, size.y, size.x + t * 2.0, t),  # alt
		Rect2(-t, 0, t, size.y),  # sol
		Rect2(size.x, 0, t, size.y),  # sağ
	]
	for r: Rect2 in rects:
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var cs := CollisionShape2D.new()
		cs.shape = shape
		cs.position = r.get_center()
		body.add_child(cs)
