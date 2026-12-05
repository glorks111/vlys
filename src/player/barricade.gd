class_name Barricade
extends Node2D
## Mühendisin barikatı: zombileri durdurur (Enemy hareketinde dışarı itilir), temas edenler hasar verir.
## Basitlik ve hız için çarpışma şekli tek bir daire.

const RADIUS := 52.0
const OUTLINE := Color("1a1410")

static var active: Array[Barricade] = []

var max_hp: float = 60.0
var hp: float = 60.0
var lifetime: float = 8.0
var _t: float = 0.0


static func clear_all() -> void:
	for b in active.duplicate():
		b.queue_free()
	active.clear()


func _ready() -> void:
	hp = max_hp
	active.append(self)


func _exit_tree() -> void:
	active.erase(self)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= lifetime or hp <= 0.0:
		queue_free()
	elif _t > lifetime - 0.5:
		queue_redraw()


## Zombiyi barikatın dışına itilmiş konumu döndürür
func resolve(enemy_pos: Vector2, enemy_radius: float) -> Vector2:
	var d := enemy_pos - global_position
	var min_d := RADIUS + enemy_radius
	var dist := d.length()
	if dist >= min_d:
		return enemy_pos
	var n := d / dist if dist > 0.01 else Vector2.RIGHT
	return global_position + n * min_d


func take_damage(amount: float) -> void:
	hp -= amount
	queue_redraw()


func _draw() -> void:
	var a := clampf(1.0 - (_t - lifetime + 0.5) / 0.5, 0.0, 1.0)   # son yarım saniyede söner
	var wood := Color("8a5a32", a)
	var dark := Color("5e3b1f", a)
	var ol := Color(OUTLINE, a)
	draw_set_transform(Vector2(0, 10), 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, RADIUS, Color(0, 0, 0, 0.3 * a))
	draw_set_transform(Vector2.ZERO)
	# Çapraz kalaslar (X ayaklar) + yatay tahtalar
	for x in [-34.0, 34.0]:
		draw_line(Vector2(x - 12, 14), Vector2(x + 12, -14), ol, 9.0)
		draw_line(Vector2(x - 12, 14), Vector2(x + 12, -14), dark, 5.0)
		draw_line(Vector2(x + 12, 14), Vector2(x - 12, -14), ol, 9.0)
		draw_line(Vector2(x + 12, 14), Vector2(x - 12, -14), dark, 5.0)
	for y in [-10.0, 2.0]:
		draw_rect(Rect2(-54, y, 108, 10), ol)
		draw_rect(Rect2(-52, y + 2, 104, 6), wood)
	# Dikenli tel
	var pts := PackedVector2Array()
	for i in 19:
		pts.append(Vector2(-50 + i * 5.6, -16 + (4.0 if i % 2 == 0 else -2.0)))
	draw_polyline(pts, Color(0.6, 0.6, 0.62, a), 1.6)
	# Can barı
	if hp < max_hp:
		draw_rect(Rect2(-30, -30, 60, 6), Color(0, 0, 0, 0.6 * a))
		draw_rect(Rect2(-30, -30, 60 * clampf(hp / max_hp, 0.0, 1.0), 6), Color(0.9, 0.7, 0.3, a))
