class_name MapProp
extends Area2D
## Haritadaki kırılabilir nesnelerin tabanı (patlayan varil, terk edilmiş araba).
## Düşman katmanında bir Area2D'dir: oyuncu mermileri çarpar (Projectile), yakın dövüş ve
## patlamalar MapProp.hit_* yardımcılarıyla vurur. Hasar miktarı değil, vuruş sayısı önemlidir.

static var active: Array[MapProp] = []

var radius: float = 24.0
var hits_left: int = 3
var blocks: bool = false      ## zombileri ve oyuncuyu durdurur (araba)
var broken: bool = false
var _flash: float = 0.0


static func clear_all() -> void:
	for p: MapProp in active.duplicate():
		p.queue_free()
	active.clear()


static func hit_circle(center: Vector2, r: float) -> void:
	for p: MapProp in active.duplicate():
		if not p.broken and center.distance_to(p.global_position) <= r + p.radius:
			p.hit()


static func hit_segment(a: Vector2, b: Vector2, half_width: float) -> void:
	for p: MapProp in active.duplicate():
		if p.broken:
			continue
		var c := Geometry2D.get_closest_point_to_segment(p.global_position, a, b)
		if c.distance_to(p.global_position) <= half_width + p.radius:
			p.hit()


static func hit_sector(origin: Vector2, dir: Vector2, r: float, half_angle: float) -> void:
	for p: MapProp in active.duplicate():
		if p.broken:
			continue
		var to_p := p.global_position - origin
		if to_p.length() <= r + p.radius and (to_p.length() < p.radius or absf(dir.angle_to(to_p)) <= half_angle):
			p.hit()


## Engelleyen nesnelerin dışına itilmiş konum (Enemy hareketi kullanır)
## Performans: 250 zombi × her obje için yöntem çağrısı + global_position okuması zombi süresinin ~%30'uydu.
## Engelleyen objelerin konum/yarıçapı fizik karesi başına bir kez düz dizilere alınır.
static var _blk_pos := PackedVector2Array()
static var _blk_rad := PackedFloat32Array()
static var _blk_frame: int = -1


static func resolve(pos: Vector2, r: float) -> Vector2:
	var f := Engine.get_physics_frames()
	if f != _blk_frame:
		_blk_frame = f
		_blk_pos.clear()
		_blk_rad.clear()
		for p in active:
			if p.blocks and not p.broken:
				_blk_pos.append(p.global_position)
				_blk_rad.append(p.radius)
	for i in _blk_pos.size():
		var c := _blk_pos[i]
		var d := pos - c
		var md := _blk_rad[i] + r
		var l2 := d.length_squared()
		if l2 < md * md:
			pos = c + (d / sqrt(l2) if l2 > 0.0001 else Vector2.RIGHT) * md
	return pos


func _init() -> void:
	collision_layer = GameConst.LAYER_ENEMY
	collision_mask = 0
	monitoring = false


func _ready() -> void:
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	cs.shape = shape
	add_child(cs)
	active.append(self)


func _exit_tree() -> void:
	active.erase(self)


func push_out(pos: Vector2, r: float) -> Vector2:
	var d := pos - global_position
	var min_d := radius + r
	if d.length() >= min_d:
		return pos
	return global_position + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * min_d


func hit(n: int = 1) -> void:
	if broken:
		return
	hits_left -= n
	_flash = 1.0
	queue_redraw()
	if hits_left <= 0:
		broken = true
		set_deferred("monitorable", false)
		_on_broken()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		queue_redraw()


func _on_broken() -> void:
	queue_free()
