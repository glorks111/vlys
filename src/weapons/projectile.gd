class_name Projectile
extends Area2D
## Havuzlanan oyuncu mermisi. Düşman Area2D'lerine örtüşmeyle çarpar.
## Delip geçme (pierce), alan patlaması (roket) ve menzil sonunda yok olmayı yönetir.

var velocity: Vector2 = Vector2.ZERO
var max_distance: float = 500.0
var traveled: float = 0.0
var style: WeaponData.Style = WeaponData.Style.SHOT
var color: Color = Color("ffe16b")

var _base_damage: float = 1.0
var _crit_chance: float = 0.0
var _crit_multiplier: float = 2.0
var _life_steal: float = 0.0
var _knockback: float = 0.0
var _pierce_left: int = 0
var _aoe_radius: float = 0.0
var _hit: Dictionary = {}   # aynı düşmana iki kez vurmasın
var _homing_target: Enemy
var _homing_timer: float = 0.0
var _tint: Color = Color.WHITE
var _effects: Array = []
var _family: StringName = &""
var _active: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func on_spawn() -> void:
	_active = true
	traveled = 0.0
	_hit.clear()


func on_despawn() -> void:
	_active = false


func launch(from: Vector2, dir: Vector2, data: WeaponData, damage: float, crit_chance: float,
		life_steal: float, weapon_range: float) -> void:
	global_position = from
	velocity = dir * data.projectile_speed
	rotation = dir.angle()
	style = data.style
	max_distance = weapon_range * 1.15
	_base_damage = damage
	_crit_chance = crit_chance
	_crit_multiplier = data.crit_multiplier
	_life_steal = life_steal
	_knockback = data.knockback
	_pierce_left = data.pierce
	_aoe_radius = data.aoe_radius
	_homing_target = null
	_homing_timer = 0.0
	_tint = data.get_tier_color()
	_effects = data.effects
	_family = data.family
	z_index = 6
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _active:
		return
	if style == WeaponData.Style.HOMING:
		_steer(delta)
	elif style == WeaponData.Style.FLAME:
		queue_redraw()
	var step := velocity * delta
	global_position += step
	traveled += step.length()
	if traveled >= max_distance:
		_finish()
		return
	var arena := Game.get_arena()
	if arena and not arena.get_rect().grow(20.0).has_point(global_position):
		_finish()


func _on_area_entered(area: Area2D) -> void:
	if not _active:
		return
	var enemy := area as Enemy
	if enemy == null or not enemy.is_alive or _hit.has(enemy.get_instance_id()):
		return
	_hit[enemy.get_instance_id()] = true
	if _aoe_radius > 0.0:
		_finish()
		return
	var info := Combat.roll(_base_damage, _crit_chance, _crit_multiplier)
	info.direction = velocity.normalized()
	info.knockback = _knockback
	info.life_steal_chance = _life_steal
	info.effects = _effects
	Combat.apply_hit(enemy, info)
	_pierce_left -= 1
	if _pierce_left < 0:
		_finish()


## Sihirli asa küresi: en yakın düşmana doğru döner
func _steer(delta: float) -> void:
	_homing_timer -= delta
	if _homing_timer <= 0.0 or _homing_target == null or not is_instance_valid(_homing_target) or not _homing_target.is_alive:
		_homing_timer = 0.15
		_homing_target = Combat.nearest_enemy(global_position, 420.0)
	if _homing_target:
		var desired := (_homing_target.global_position - global_position).angle()
		var ang := rotate_toward(velocity.angle(), desired, 7.0 * delta)
		velocity = Vector2.from_angle(ang) * velocity.length()
		rotation = ang


func _finish() -> void:
	if not _active:
		return
	_active = false
	if _aoe_radius > 0.0:
		Combat.explode(global_position, _aoe_radius, _base_damage, _crit_chance, _crit_multiplier, _knockback, _life_steal, _effects)
	Pools.despawn(self)


func _draw() -> void:
	var outline := Color("2b1d2e")
	match _family:
		&"molotov":   # dönen şişe
			draw_rect(Rect2(-8, -5, 13, 10), outline)
			draw_rect(Rect2(-6, -3.5, 10, 7), Color(0.45, 0.7, 0.35))
			draw_rect(Rect2(5, -2, 6, 4), Color("e8dcc0"))
			draw_circle(Vector2(12, 0), 4.0, Color(1.0, 0.6, 0.15, 0.9))
			return
		&"dart":
			draw_line(Vector2(-12, 0), Vector2(6, 0), outline, 5.0, true)
			draw_line(Vector2(-11, 0), Vector2(5, 0), Color("e8e8e8"), 2.5, true)
			draw_colored_polygon(PackedVector2Array([Vector2(-12, -5), Vector2(-6, 0), Vector2(-12, 5)]), Color("4fa36b"))
			return
		&"nailgun":
			draw_line(Vector2(-8, 0), Vector2(6, 0), outline, 5.0, true)
			draw_line(Vector2(-7, 0), Vector2(5, 0), Color("c9ced6"), 2.5, true)
			return
	match style:
		WeaponData.Style.PIERCE:
			draw_line(Vector2(-26, 0), Vector2(8, 0), outline, 8.0, true)
			draw_line(Vector2(-24, 0), Vector2(6, 0), Color("fff7c2"), 4.0, true)
		WeaponData.Style.EXPLOSIVE:
			draw_circle(Vector2(-12, 0), 6.0, Color(1.0, 0.6, 0.2, 0.7))
			draw_rect(Rect2(-10, -6, 20, 12), outline)
			draw_rect(Rect2(-8, -4, 16, 8), Color("c9d6a3"))
			draw_circle(Vector2(10, 0), 6.0, outline)
			draw_circle(Vector2(10, 0), 4.0, Color("ff5a4f"))
		WeaponData.Style.FLAME:
			var t := clampf(traveled / maxf(max_distance, 1.0), 0.0, 1.0)
			var r := lerpf(7.0, 20.0, t)
			var a := 1.0 - t * 0.8
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.45, 0.15, 0.55 * a))
			draw_circle(Vector2.ZERO, r * 0.6, Color(1.0, 0.8, 0.3, 0.8 * a))
		WeaponData.Style.HOMING:
			draw_circle(Vector2(-10, 0), 5.0, Color(_tint, 0.35))
			draw_circle(Vector2.ZERO, 9.0, outline)
			draw_circle(Vector2.ZERO, 7.0, _tint.lightened(0.35))
			draw_circle(Vector2(-2, -2), 2.5, Color.WHITE)
		WeaponData.Style.SPREAD, WeaponData.Style.AUTO:
			draw_circle(Vector2.ZERO, 6.0, outline)
			draw_circle(Vector2.ZERO, 3.8, Color("ffe16b"))
		_:
			draw_line(Vector2(-8, 0), Vector2(4, 0), outline, 11.0, true)
			draw_line(Vector2(-7, 0), Vector2(3, 0), Color("ffe16b"), 6.0, true)
