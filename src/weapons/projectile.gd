class_name Projectile
extends Area2D
## Havuzlanan oyuncu mermisi. Düşmanlara WaveManager'ın paylaşılan ızgarasıyla çarpar (zombilerin fizik şekli yok);
## harita objelerine (MapProp) fizik örtüşmesiyle.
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
var _tint: Color = Color.WHITE
var _effects: Array = []
var _family: StringName = &""
var source: StringName = &"ranged"   ## taret mermileri &"turret" (başarım takibi)
var _active: bool = false
const HIT_RADIUS := 7.0
static var _near: Array[Enemy] = []


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func on_spawn() -> void:
	_active = true
	scale = Vector2.ONE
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
	_tint = data.get_tier_color()
	_effects = data.effects
	_family = data.family
	source = &"ranged"
	z_index = 6
	queue_redraw()


## Askeri Teçhizat sinerjisi: güçlendirilmiş delici mermi
func empower(extra_pierce: int) -> void:
	_pierce_left += extra_pierce
	_tint = Color("ffe14a")
	scale = Vector2.ONE * 1.5
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _active:
		return
	if style == WeaponData.Style.FLAME:
		queue_redraw()
	var step := velocity * delta
	global_position += step
	traveled += step.length()
	if traveled >= max_distance:
		_finish()
		return
	if not BossBrain.shielded.is_empty() and BossBrain.blocks_projectile(global_position):
		_finish()   # Nekro-Parazit'in kemik kalkanı mermiyi yuttu
		return
	var arena := Game.get_arena()
	if arena and not arena.get_rect().grow(20.0).has_point(global_position):
		_finish()
		return
	_check_enemies()


## Izgara ile isabet: bu karede değdiği düşmanlar (en yakından uzağa; delip geçme sırası doğru olsun)
func _check_enemies() -> void:
	_near.clear()
	WaveManager.enemies_near(global_position, HIT_RADIUS * scale.x, _near)
	if _near.is_empty():
		return
	if _near.size() > 1:
		var p := global_position
		_near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return p.distance_squared_to(a.global_position) < p.distance_squared_to(b.global_position))
	for e in _near:
		if not _active:
			return
		_hit_enemy(e)


func _on_area_entered(area: Area2D) -> void:
	if not _active:
		return
	if area is MapProp:
		var prop := area as MapProp
		if prop.broken or _hit.has(prop.get_instance_id()):
			return
		_hit[prop.get_instance_id()] = true
		prop.hit()
		if _aoe_radius > 0.0 or prop.blocks:
			_finish()
		return
	var enemy := area as Enemy
	if enemy:
		_hit_enemy(enemy)


func _hit_enemy(enemy: Enemy) -> void:
	if not enemy.is_alive or _hit.has(enemy.get_instance_id()):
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
	info.source = source
	Combat.apply_hit(enemy, info)
	_pierce_left -= 1
	if _pierce_left < 0:
		_finish()


func _finish() -> void:
	if not _active:
		return
	_active = false
	if _aoe_radius > 0.0:
		Combat.explode(global_position, _aoe_radius, _base_damage, _crit_chance, _crit_multiplier, _knockback, _life_steal, _effects, source)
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
		&"slingshot":   # taş
			draw_circle(Vector2.ZERO, 5.5, outline)
			draw_circle(Vector2.ZERO, 3.8, Color("9aa0a8"))
			return
		&"syringe_gun":   # yeşil sıvılı şırınga
			draw_line(Vector2(-12, 0), Vector2(8, 0), outline, 6.0, true)
			draw_line(Vector2(-11, 0), Vector2(1, 0), Color(0.4, 0.95, 0.5), 3.5, true)
			draw_line(Vector2(1, 0), Vector2(8, 0), Color("d7dde6"), 1.5, true)
			return
		&"taser":   # elektrik oku
			draw_polyline(PackedVector2Array([Vector2(-14, 0), Vector2(-8, -4), Vector2(-2, 3), Vector2(4, -2), Vector2(8, 0)]), Color(0.55, 0.85, 1.0, 0.6), 6.0)
			draw_polyline(PackedVector2Array([Vector2(-14, 0), Vector2(-8, -4), Vector2(-2, 3), Vector2(4, -2), Vector2(8, 0)]), Color("f2fbff"), 2.0)
			return
		&"acid_sprayer":   # asit damlası
			draw_circle(Vector2.ZERO, 7.0, Color(0.45, 0.9, 0.2, 0.35))
			draw_circle(Vector2.ZERO, 4.5, Color("a8f04a"))
			return
		&"dynamite":   # dönen dinamit
			draw_rect(Rect2(-9, -4, 16, 8), outline)
			draw_rect(Rect2(-7, -2.5, 12, 5), Color("c8352b"))
			draw_circle(Vector2(10, -3), 3.5, Color(1.0, 0.7, 0.2, 0.95))
			return
		&"grenade_launcher":   # bomba
			draw_circle(Vector2.ZERO, 7.0, outline)
			draw_circle(Vector2.ZERO, 5.0, Color("5f7a34"))
			draw_circle(Vector2(-2, -2), 1.6, Color("c9d6a3"))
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
		WeaponData.Style.SPREAD, WeaponData.Style.AUTO:
			draw_circle(Vector2.ZERO, 6.0, outline)
			draw_circle(Vector2.ZERO, 3.8, Color("ffe16b"))
		_:
			draw_line(Vector2(-8, 0), Vector2(4, 0), outline, 11.0, true)
			draw_line(Vector2(-7, 0), Vector2(3, 0), Color("ffe16b"), 6.0, true)
