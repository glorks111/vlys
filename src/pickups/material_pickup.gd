class_name MaterialPickup
extends Node2D
## Düşmanların düşürdüğü malzeme (para + XP). Havuzlanır.
## Oyuncu toplama menziline girince ona doğru hızlanarak uçar.
## Performans: fizik alanı yok; oyuncuya uzaklık kontrolü yeterli.

const MAX_ON_FIELD := 250   ## fazlası mevcut malzemelere eklenir
const COLLECT_DISTANCE := 28.0

static var all: Array[MaterialPickup] = []

var value: int = 1:
	set(v):
		value = v
		queue_redraw()
		if _gem:
			_gem.queue_redraw()

var _attracted: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _scatter: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _gem: Node2D   # kristal: bir kez çizilir, süzülmesi yalnızca konumla (her karede çizim yok)


func _ready() -> void:
	_gem = Node2D.new()
	_gem.draw.connect(_draw_gem)
	add_child(_gem)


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
	z_index = 0   # zeminin (Arena, z=0) üstünde; sahne sırası aktörlerin altında tutar
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func on_despawn() -> void:
	all.erase(self)


func _exit_tree() -> void:
	all.erase(self)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _attracted:
		_gem.position.y = sin(_t * 4.0) * 2.5   # süzülme
	elif _gem.position.y != 0.0:
		_gem.position.y = 0.0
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
		Sfx.pickup()
		Pools.despawn(self)


func _size() -> float:
	return 9.0 + minf(float(value - 1), 6.0) * 1.2


func _draw() -> void:
	var s := _size()
	DrawUtil.soft_shadow(self, Vector2(0, s + 4), s * 0.75, 3.0)


func _draw_gem() -> void:
	var s := _size()
	var g := _gem
	var o := Vector2(0, -3.0)
	# Parlayan hale: yerde rahat fark edilsin
	for i in 2:
		g.draw_circle(o, s * (2.0 - i * 0.6), Color(0.45, 1.0, 0.55, 0.11 * (i + 1)))
	var top := o + Vector2(0, -s)
	var right := o + Vector2(s * 0.75, 0)
	var bottom := o + Vector2(0, s)
	var left := o + Vector2(-s * 0.75, 0)
	var outline := PackedVector2Array([top, right, bottom, left, top])
	g.draw_polyline(outline, DrawUtil.OUTLINE, 4.5)
	# Dört yüzlü kristal: sol üst açık, sağ alt koyu
	g.draw_colored_polygon(PackedVector2Array([top, o, left]), Color("b6ffc4"))
	g.draw_colored_polygon(PackedVector2Array([top, right, o]), Color("74ec8f"))
	g.draw_colored_polygon(PackedVector2Array([left, o, bottom]), Color("43c466"))
	g.draw_colored_polygon(PackedVector2Array([o, right, bottom]), Color("26904a"))
	# Parıltı
	var sp := o + Vector2(-s * 0.28, -s * 0.42)
	g.draw_line(sp - Vector2(3, 0), sp + Vector2(3, 0), Color(1, 1, 1, 0.9), 1.5)
	g.draw_line(sp - Vector2(0, 3), sp + Vector2(0, 3), Color(1, 1, 1, 0.9), 1.5)
