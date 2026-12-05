class_name Enemy
extends Area2D
## Düşman tabanı (Aşama 3: silahları test etmek için basit kovalayan düşman).
## Aşama 4'te tür davranışları (atıcı, bölünen, intiharcı, elit), ayrışma ve uyarı X'i eklenecek.
##
## Performans: CharacterBody2D yerine Area2D + elle hareket. Duvar çarpışması yerine arenaya sıkıştırma.
## Mermiler Area2D örtüşmesiyle, yakın dövüş Combat'taki geometrik sorgularla vurur.

## Sahnedeki tüm canlı düşmanlar (hedef bulma için)
static var active: Array[Enemy] = []

var data: EnemyData
var max_hp: float = 10.0
var hp: float = 10.0
var speed: float = 150.0
var contact_damage: float = 1.0
var radius: float = 18.0
var is_alive: bool = false

var _knockback: Vector2 = Vector2.ZERO
var _knockback_resistance: float = 0.0

@onready var visual: PlaceholderShape = $Visual
@onready var shape: CollisionShape2D = $CollisionShape2D


func setup(p_data: EnemyData, hp_multiplier: float, damage_multiplier: float) -> void:
	data = p_data
	max_hp = maxf(1.0, data.max_hp * hp_multiplier)
	hp = max_hp
	speed = data.speed * randf_range(0.9, 1.1)
	contact_damage = data.contact_damage * damage_multiplier
	radius = data.radius
	_knockback_resistance = data.knockback_resistance
	visual.radius = radius
	visual.fill_color = data.color
	visual.shape = data.shape
	visual.draw_face = true
	(shape.shape as CircleShape2D).radius = radius


func on_spawn() -> void:
	is_alive = true
	_knockback = Vector2.ZERO
	visual.flash = 0.0
	if not active.has(self):
		active.append(self)


func on_despawn() -> void:
	is_alive = false
	active.erase(self)


func _exit_tree() -> void:
	active.erase(self)


func _physics_process(delta: float) -> void:
	if not is_alive:
		return
	var player := Game.get_player()
	var arena := Game.get_arena()
	if player == null or arena == null:
		return
	var to_player := player.global_position - global_position
	var dir := to_player.normalized()
	_knockback = _knockback.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	global_position += (dir * speed + _knockback) * delta
	global_position = arena.clamp_inside(global_position, radius)
	visual.set_facing(dir.x)

	# Temas hasarı
	if to_player.length() < radius + 20.0:
		player.take_damage(contact_damage)


## Vuruş al. Öldüyse true.
func take_hit(info: HitInfo) -> bool:
	if not is_alive:
		return false
	hp -= info.amount
	visual.hit_flash()
	if info.knockback > 0.0:
		_knockback += info.direction * info.knockback * (1.0 - _knockback_resistance) * 6.0
	Fx.damage_number(global_position, info.amount, info.is_crit)
	Events.damage_dealt.emit(global_position, info.amount, info.is_crit)
	if hp <= 0.0:
		die()
		return true
	return false


func die() -> void:
	if not is_alive:
		return
	is_alive = false
	RunState.kills += 1
	Events.enemy_killed.emit(self, global_position)
	# TODO Aşama 5: malzeme düşür
	Pools.despawn(self)


## Dalga bitince ödülsüz kaldırma
func remove_silently() -> void:
	is_alive = false
	Pools.despawn(self)
