class_name Enemy
extends Area2D
## Tüm düşman türleri için ortak sınıf. Davranış EnemyData.behavior ile seçilir:
##   CHASER   Koşucu   : düz kovalar
##   TANK     Tank     : yavaş, çok canlı, geri itmeye dirençli (CHASER hareketi)
##   SHOOTER  Atıcı    : mesafesini korur, uyarı verip mermi atar
##   SPLITTER Bölünen  : ölünce küçük düşmanlara ayrılır (CHASER hareketi)
##   KAMIKAZE İntiharcı: yaklaşır, yanıp söner ve patlar
##   ELITE    Elit     : mini boss; halka mermi saldırısı + uyarılı hücum, can barı
##
## Performans: CharacterBody2D yerine Area2D + elle hareket; duvar yerine arenaya sıkıştırma.
## Üst üste binmeyi WaveManager'daki ızgara tabanlı ayrışma (separation) önler.

enum AiState { MOVE, WINDUP, CHARGE, ARMED }

const BULLET_SCENE := preload("res://src/enemies/enemy_bullet.tscn")
const MATERIAL_SCENE := preload("res://src/pickups/material_pickup.tscn")

## Sahnedeki tüm canlı düşmanlar (hedef bulma, ayrışma için)
static var active: Array[Enemy] = []

var data: EnemyData
var max_hp: float = 10.0
var hp: float = 10.0
var speed: float = 150.0
var contact_damage: float = 1.0
var radius: float = 18.0
var mass: float = 1.0
var is_alive: bool = false
var separation: Vector2 = Vector2.ZERO   ## WaveManager her fizik karesinde yazar

var _damage_mult: float = 1.0
var _knockback: Vector2 = Vector2.ZERO
var _knockback_resistance: float = 0.0
var _attack_timer: float = 0.0
var _state: AiState = AiState.MOVE
var _state_timer: float = 0.0
var _charge_dir: Vector2 = Vector2.ZERO
var _strafe_sign: float = 1.0

@onready var visual: CreatureVisual = $Visual
@onready var shape: CollisionShape2D = $CollisionShape2D


func setup(p_data: EnemyData, hp_multiplier: float, damage_multiplier: float, speed_multiplier: float = 1.0) -> void:
	data = p_data
	max_hp = maxf(1.0, data.max_hp * hp_multiplier)
	hp = max_hp
	speed = data.speed * speed_multiplier * randf_range(0.92, 1.08)
	_damage_mult = damage_multiplier
	contact_damage = data.contact_damage * damage_multiplier
	radius = data.radius
	mass = pow(radius / 20.0, 2.0)
	_knockback_resistance = data.knockback_resistance
	_attack_timer = data.attack_cooldown * randf_range(0.5, 1.0)
	_state = AiState.MOVE
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	visual.species = data.species
	visual.radius = radius
	visual.main_color = data.color
	visual.outline_width = data.outline_width
	visual.scale = Vector2.ONE
	visual.flash = 0.0
	(shape.shape as CircleShape2D).radius = radius
	queue_redraw()


func on_spawn() -> void:
	is_alive = true
	_knockback = Vector2.ZERO
	separation = Vector2.ZERO
	if not active.has(self):
		active.append(self)


func on_despawn() -> void:
	is_alive = false
	active.erase(self)


func _exit_tree() -> void:
	active.erase(self)


func is_elite() -> bool:
	return data != null and data.behavior == EnemyData.Behavior.ELITE


# ---------------- Hareket / yapay zekâ ----------------

func _physics_process(delta: float) -> void:
	if not is_alive:
		return
	var player := Game.get_player()
	var arena := Game.get_arena()
	if player == null or arena == null:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var dir := to_player / maxf(dist, 0.001)
	_knockback = _knockback.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))

	var move: Vector2
	match data.behavior:
		EnemyData.Behavior.SHOOTER:
			move = _ai_shooter(delta, dir, dist)
		EnemyData.Behavior.KAMIKAZE:
			move = _ai_kamikaze(delta, dir, dist, player)
		EnemyData.Behavior.ELITE:
			move = _ai_elite(delta, dir, dist)
		_:
			move = dir * speed

	if not is_alive:   # patlamış olabilir
		return
	global_position += (move + _knockback + separation) * delta
	global_position = arena.clamp_inside(global_position, radius)
	if absf(move.x) > 1.0:
		visual.set_facing(move.x)

	if contact_damage > 0.0 and dist < radius + player.hit_radius:
		player.take_damage(contact_damage)


func _ai_shooter(delta: float, dir: Vector2, dist: float) -> Vector2:
	var pref := data.preferred_distance if data.preferred_distance > 0.0 else 320.0
	var move: Vector2
	if dist > pref + 50.0:
		move = dir * speed
	elif dist < pref - 50.0:
		move = -dir * speed * 0.8
	else:
		move = dir.orthogonal() * _strafe_sign * speed * 0.4

	_attack_timer -= delta
	if _state == AiState.WINDUP:
		_state_timer -= delta
		move *= 0.2
		if _state_timer <= 0.0:
			_fire(dir)
			_state = AiState.MOVE
	elif _attack_timer <= 0.0 and dist < 750.0:
		_state = AiState.WINDUP
		_state_timer = 0.4
		_attack_timer = data.attack_cooldown * randf_range(0.85, 1.15)
		visual.hit_flash(0.4)   # ateş etmeden önce parlar (uyarı)
	return move


func _ai_kamikaze(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	match _state:
		AiState.MOVE:
			if dist < radius + player.hit_radius + 45.0:
				_state = AiState.ARMED
				_state_timer = 0.7
			return dir * speed
		AiState.ARMED:
			_state_timer -= delta
			visual.flash = 1.0 if fmod(_state_timer, 0.16) < 0.08 else 0.0
			visual.scale = Vector2.ONE * (1.0 + (0.7 - _state_timer) * 0.6)
			if _state_timer <= 0.0:
				_explode(player)
			return Vector2.ZERO
	return dir * speed


func _ai_elite(delta: float, dir: Vector2, dist: float) -> Vector2:
	_attack_timer -= delta
	match _state:
		AiState.MOVE:
			if _attack_timer <= 0.0:
				if randf() < 0.5 and dist < 650.0:
					_state = AiState.WINDUP   # hücum uyarısı
					_state_timer = 0.7
					_charge_dir = dir
					queue_redraw()
				else:
					_burst()
					_attack_timer = data.attack_cooldown
			return dir * speed
		AiState.WINDUP:
			_state_timer -= delta
			visual.flash = 0.5 + 0.5 * sin(_state_timer * 40.0)
			if _state_timer <= 0.0:
				_state = AiState.CHARGE
				_state_timer = 0.45
				visual.flash = 0.0
				queue_redraw()
			return Vector2.ZERO
		AiState.CHARGE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = AiState.MOVE
				_attack_timer = data.attack_cooldown
			return _charge_dir * speed * data.charge_speed_multiplier
	return dir * speed


# ---------------- Saldırılar ----------------

func _fire(dir: Vector2) -> void:
	_spawn_bullet(dir)


func _burst() -> void:
	var n := maxi(data.burst_count, 1)
	var offset := randf() * TAU
	for i in n:
		_spawn_bullet(Vector2.from_angle(offset + TAU * float(i) / float(n)))


func _spawn_bullet(dir: Vector2) -> void:
	if Game.current == null:
		return
	var b := Pools.spawn(BULLET_SCENE, Game.current.projectiles_root) as EnemyBullet
	b.fire(global_position + dir * (radius + 6.0), dir, data.projectile_speed, data.projectile_damage * _damage_mult)


func _explode(player: Player) -> void:
	var r := data.explode_radius if data.explode_radius > 0.0 else 110.0
	if player.global_position.distance_to(global_position) < r + player.hit_radius:
		player.take_damage(data.explode_damage * _damage_mult)
	Fx.explosion(global_position, r)
	Events.screen_shake_requested.emit(0.3, 0.2)
	die()


# ---------------- Hasar ----------------

## Vuruş al. Öldüyse true.
func take_hit(info: HitInfo) -> bool:
	if not is_alive:
		return false
	hp -= info.amount
	if _state != AiState.ARMED:
		visual.hit_flash()
	if info.knockback > 0.0:
		_knockback += info.direction * info.knockback * (1.0 - _knockback_resistance) * 6.0
	Fx.damage_number(global_position, info.amount, info.is_crit)
	Events.damage_dealt.emit(global_position, info.amount, info.is_crit)
	if is_elite():
		queue_redraw()
	if hp <= 0.0:
		die()
		return true
	return false


func die() -> void:
	if not is_alive:
		return
	is_alive = false
	RunState.kills += 1
	if data.split_into != null:
		# Fizik geri çağrısı (mermi isabeti) içinde yeni Area2D eklenemez: ertele
		_spawn_splits.call_deferred(data.split_into, data.split_count, global_position)
	Events.enemy_killed.emit(self, global_position)
	if Game.current and randf() < data.drop_chance:
		MaterialPickup.drop(global_position, data.material_drop, MATERIAL_SCENE, Game.current.pickups_root)
	Pools.despawn(self)


static func _spawn_splits(split_data: EnemyData, count: int, at: Vector2) -> void:
	if Game.current == null:
		return
	for i in count:
		var child := Game.current.wave_manager.spawn_enemy_now(split_data, at)
		if child:
			child.push(Vector2.from_angle(TAU * float(i) / float(count) + randf()) * 220.0)


func push(impulse: Vector2) -> void:
	_knockback += impulse


## Dalga bitince ödülsüz kaldırma
func remove_silently() -> void:
	is_alive = false
	Pools.despawn(self)


# ---------------- Çizim (elit can barı, hücum uyarısı) ----------------

func _draw() -> void:
	if not is_elite():
		return
	if _state == AiState.WINDUP:
		draw_line(Vector2.ZERO, _charge_dir * 320.0, Color(1, 0.2, 0.25, 0.35), radius * 1.6, true)
	var w := radius * 2.2
	var y := -radius * 1.75 - 16.0
	draw_rect(Rect2(-w * 0.5 - 3, y - 3, w + 6, 14), Color("2b1d2e"))
	draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 8), Color("ff4f5e"))
