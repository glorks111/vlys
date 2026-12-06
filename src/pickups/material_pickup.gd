class_name MaterialPickup
extends Node2D
## Düşmanların düşürdüğü malzeme (para + XP). Havuzlanır.
## Oyuncu toplama menziline girince ona doğru hızlanarak uçar.
## Performans: fizik alanı yok; oyuncuya uzaklık kontrolü yeterli.

const MAX_ON_FIELD := 250   ## fazlası mevcut malzemelere eklenir
const COLLECT_DISTANCE := 28.0

static var all: Array[MaterialPickup] = []

var value: int = 1:
	set(v): value = v; queue_redraw()

var _attracted: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _scatter: Vector2 = Vector2.ZERO
var _t: float = 0.0


## Bir noktaya `amount` kadar malzeme düşürür.
static func drop(at: Vector2, amount: int, scene: PackedScene, parent: Node) -> void:
	for i in amount:
		if all.size() >= MAX_ON_FIELD:
			all.pick_random().value += 1
			continue
		var m := Pools.spawn(scene, parent) as MaterialPickup
		m.global_position = at
		m.value = 1
		m._scatter = Vector2.from_angle(randf() * TAU) * randf_range(60.0, 180.0)


## Yerdeki tüm malzemelerin toplam değeri (dalga sonu için)
static func total_value() -> int:
	var sum := 0
	for m in all:
		sum += m.value
	return sum


## Tümünü oyuncuya çeker (Hasat Zamanı ultisi)
static func collect_all_to(_player: Node2D) -> void:
	for m in all:
		m._attracted = true
		m._scatter = Vector2.ZERO


static func clear_all() -> void:
	for m in all.duplicate():
		Pools.despawn(m)


func on_spawn() -> void:
	if not all.has(self):
		all.append(self)
	_attracted = false
	_velocity = Vector2.ZERO
	_t = randf() * TAU
	z_index = -1
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func on_despawn() -> void:
	all.erase(self)


func _exit_tree() -> void:
	all.erase(self)


func _physics_process(delta: float) -> void:
	var player := Game.get_player()
	if player == null:
		return
	if _scatter != Vector2.ZERO:
		global_position += _scatter * delta
		_scatter = _scatter.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
		if _scatter.length_squared() < 4.0:
			_scatter = Vector2.ZERO
		var arena := Game.get_arena()
		if arena:
			global_position = arena.clamp_inside(global_position, 20.0)
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	if not _attracted:
		if dist < player.pickup_radius and not player.is_dead:
			_attracted = true
		return
	_velocity = _velocity.move_toward(to_player / maxf(dist, 0.001) * 1100.0, 3200.0 * delta)
	global_position += _velocity * delta
	if dist < COLLECT_DISTANCE:
		RunState.collect_material(value)
		Pools.despawn(self)


func _draw() -> void:
	var s := 9.0 + minf(float(value - 1), 6.0) * 1.2
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, 0), Vector2(0, s), Vector2(-s * 0.75, 0)])
	DrawUtil.shadow(self, Vector2(0, s + 3), s * 0.7, 2.5)
	DrawUtil.shape(self, pts, Color("6fe08a"), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -s * 0.7), Vector2(s * 0.35, -s * 0.1), Vector2(0, 0)]),
			Color(1, 1, 1, 0.65))
