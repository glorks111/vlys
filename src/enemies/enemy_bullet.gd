class_name EnemyBullet
extends Node2D
## Havuzlanan düşman mermisi. Fizik sorgusu yerine oyuncuya uzaklık kontrolü (çok ucuz).

const RADIUS := 9.0

var velocity: Vector2 = Vector2.ZERO
var damage: float = 1.0
var _life: float = 0.0
var _active: bool = false
var _land_dist: float = -1.0   ## > 0 ise bu kadar yol gidince yere düşer ve asit gölü bırakır


func on_spawn() -> void:
	_active = true


func on_despawn() -> void:
	_active = false


func fire(from: Vector2, dir: Vector2, speed: float, dmg: float) -> void:
	global_position = from
	velocity = dir * speed
	damage = dmg
	_life = 5.0
	_land_dist = -1.0
	z_index = 7
	queue_redraw()


func land_at(distance: float) -> void:
	_land_dist = distance


func _physics_process(delta: float) -> void:
	if not _active:
		return
	global_position += velocity * delta
	_life -= delta
	if _land_dist > 0.0:
		_land_dist -= velocity.length() * delta
		if _land_dist <= 0.0:
			AcidPool.spawn(global_position, RunState.danger_rules())
			_finish()
			return
	var player := Game.get_player()
	if player and not player.is_dead and global_position.distance_to(player.global_position) < RADIUS + player.hit_radius:
		player.damage_tag = "mermi"
		player.take_damage_from(damage, global_position)
		if _land_dist > 0.0:
			AcidPool.spawn(global_position, RunState.danger_rules())
		_finish()
		return
	var arena := Game.get_arena()
	if _life <= 0.0 or (arena and not arena.get_rect().grow(30.0).has_point(global_position)):
		_finish()


func _finish() -> void:
	if _active:
		_active = false
		Pools.despawn(self)


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS + 2.5, Color("2b1d2e"))
	draw_circle(Vector2.ZERO, RADIUS - 1.5, Color("8fe03a"))   # asit
	draw_circle(Vector2(-2.5, -2.5), 2.5, Color(1, 1, 1, 0.8))
