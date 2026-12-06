class_name Enemy
extends Area2D
## Tüm düşman türleri için ortak sınıf. Davranış EnemyData.behavior ile seçilir:
##   CHASER   Koşan Zombi / Sürünen : düz kovalar
##   TANK     Zırhlı Zombi          : yavaş, çok canlı, geri itmeye dirençli (CHASER hareketi)
##   SHOOTER  Asit Tüküren          : mesafesini korur, uyarı verip asit tükürür
##   SPLITTER Kokuşmuş Zombi        : ölünce sürünen zombilere ayrılır (CHASER hareketi)
##   KAMIKAZE Patlayan Şişko        : yaklaşır, şişip yanıp söner ve patlar
##   ELITE    Dev Zombi (elit)      : halka asit saldırısı + uyarılı hücum, can barı
##   BOSS     Ezici / Sıfır Hasta   : saldırı kalıpları BossBrain alt sınıflarında (src/enemies/bosses)
## Durum etkileri: kanama, yanma (0,5 sn'de bir hasar), yavaşlatma.
##
## Performans: CharacterBody2D yerine Area2D + elle hareket; duvar yerine arenaya sıkıştırma.
## Üst üste binmeyi WaveManager'daki ızgara tabanlı ayrışma (separation) önler.

enum AiState { MOVE, WINDUP, CHARGE, ARMED }

const BULLET_SCENE := preload("res://src/enemies/enemy_bullet.tscn")
const MATERIAL_SCENE := preload("res://src/pickups/material_pickup.tscn")

## Sahnedeki tüm canlı düşmanlar (hedef bulma, ayrışma için)
static var active: Array[Enemy] = []
## Olaylar: yakındaki zombileri kendine çeken hedef (yaralı hayatta kalan, işaret fişeği). take_damage(x) olmalı.
static var lure: Node2D
static var light_slow: StreetLights   ## elektrik kesintisi: ışığa giren zombiler yavaşlar
const LURE_RADIUS := 420.0

var data: EnemyData
var max_hp: float = 10.0
var hp: float = 10.0
var speed: float = 150.0
var contact_damage: float = 1.0
var radius: float = 18.0
var mass: float = 1.0
var is_alive: bool = false
var separation: Vector2 = Vector2.ZERO   ## WaveManager her fizik karesinde yazar
var revived: bool = false   ## Tehlike 5: bir kez yeniden kalktı
var brain: BossBrain   ## yalnızca boss'larda
var last_hit_source: StringName = &""   ## son vuran kaynak (öldürme sayaçları: yakın/ateşli/taret)

var _damage_mult: float = 1.0
var _knockback: Vector2 = Vector2.ZERO
var _knockback_resistance: float = 0.0
var _attack_timer: float = 0.0
var _state: AiState = AiState.MOVE
var _state_timer: float = 0.0
var _charge_dir: Vector2 = Vector2.ZERO
var _strafe_sign: float = 1.0
# Durum etkileri
var _bleed_dps: float = 0.0
var _bleed_t: float = 0.0
var _burn_dps: float = 0.0
var _burn_t: float = 0.0
var _slow: float = 0.0
var _slow_t: float = 0.0
var _dot_timer: float = 0.0

@onready var visual: ZombieVisual = $Visual
@onready var shape: CollisionShape2D = $CollisionShape2D


func setup(p_data: EnemyData, hp_multiplier: float, damage_multiplier: float, speed_multiplier: float = 1.0) -> void:
	data = p_data
	revived = false
	visual.lift = 0.0
	last_hit_source = &""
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
	brain = BossBrain.create(data.boss_kind, self) if data.behavior == EnemyData.Behavior.BOSS else null
	queue_redraw()


func on_spawn() -> void:
	is_alive = true
	_knockback = Vector2.ZERO
	_bleed_t = 0.0
	_burn_t = 0.0
	_slow_t = 0.0
	_dot_timer = 0.0
	visual.modulate = Color.WHITE
	separation = Vector2.ZERO
	if not active.has(self):
		active.append(self)


func on_despawn() -> void:
	is_alive = false
	active.erase(self)


func _exit_tree() -> void:
	active.erase(self)


## Elit ya da boss (ölüm patlaması, yeniden kalkmama vb. için)
func is_elite() -> bool:
	return data != null and (data.behavior == EnemyData.Behavior.ELITE or data.behavior == EnemyData.Behavior.BOSS)


func is_boss() -> bool:
	return data != null and data.behavior == EnemyData.Behavior.BOSS


func damage_multiplier() -> float:
	return _damage_mult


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
	var lured := false
	if lure != null and data.behavior != EnemyData.Behavior.BOSS and is_instance_valid(lure):
		var to_l := lure.global_position - global_position
		var dl := to_l.length()
		if dl < LURE_RADIUS and dl < dist:
			dir = to_l / maxf(dl, 0.001)
			lured = true
			if dl < radius + 34.0:
				lure.call(&"take_damage", contact_damage * 1.5 * delta)
	_knockback = _knockback.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	if _bleed_t > 0.0 or _burn_t > 0.0 or _slow_t > 0.0:
		_tick_status(delta)
		if not is_alive:
			return

	var move: Vector2
	match data.behavior:
		EnemyData.Behavior.SHOOTER:
			move = _ai_shooter(delta, dir, dist)
		EnemyData.Behavior.KAMIKAZE:
			move = _ai_kamikaze(delta, dir, dist, player)
		EnemyData.Behavior.ELITE:
			move = _ai_elite(delta, dir, dist)
		EnemyData.Behavior.BOSS:
			move = brain.tick(delta, dir, dist, player)
		_:
			move = dir * speed

	if not is_alive:   # patlamış olabilir
		return
	if _slow_t > 0.0:
		move *= 1.0 - _slow
	if light_slow != null and light_slow.is_lit(global_position):
		move *= 0.5
	global_position += (move + _knockback + separation) * delta
	if not MapProp.active.is_empty():
		global_position = MapProp.resolve(global_position, radius)
	if not Barricade.active.is_empty():
		_resolve_barricades(delta)
	global_position = arena.clamp_inside(global_position, radius)
	if absf(move.x) > 1.0:
		visual.set_facing(move.x)

	if contact_damage > 0.0 and dist < radius + player.hit_radius and not (brain and brain.is_airborne()):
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


func _resolve_barricades(delta: float) -> void:
	for b in Barricade.active:
		var p := b.resolve(global_position, radius)
		if p != global_position:
			global_position = p
			b.take_damage(maxf(contact_damage, 1.0) * 2.0 * delta)


# ---------------- Durum etkileri ----------------

func add_bleed(dps: float, duration: float) -> void:
	dps *= Synergy.bleed_multiplier()   # Kasaphane sinerjisi
	_bleed_dps = maxf(_bleed_dps if _bleed_t > 0.0 else 0.0, dps)
	_bleed_t = maxf(_bleed_t, duration)
	_update_tint()


func add_burn(dps: float, duration: float) -> void:
	_burn_dps = maxf(_burn_dps if _burn_t > 0.0 else 0.0, dps)
	_burn_t = maxf(_burn_t, duration)
	_update_tint()


func add_slow(amount: float, duration: float) -> void:
	_slow = maxf(_slow if _slow_t > 0.0 else 0.0, amount)
	_slow_t = maxf(_slow_t, duration)
	_update_tint()


func is_bleeding() -> bool:
	return _bleed_t > 0.0


func _tick_status(delta: float) -> void:
	_bleed_t = maxf(_bleed_t - delta, 0.0)
	_burn_t = maxf(_burn_t - delta, 0.0)
	_slow_t = maxf(_slow_t - delta, 0.0)
	_dot_timer += delta
	if _dot_timer >= 0.5:
		_dot_timer -= 0.5
		var dmg := (_bleed_dps if _bleed_t > 0.0 else 0.0) + (_burn_dps if _burn_t > 0.0 else 0.0)
		if dmg > 0.0:
			var info := HitInfo.new()
			info.amount = maxi(1, roundi(dmg * 0.5))
			take_hit(info, false)
	if is_alive:
		_update_tint()


func _update_tint() -> void:
	var c := Color.WHITE
	if _burn_t > 0.0:
		c = Color(1.0, 0.72, 0.5)
	elif _bleed_t > 0.0:
		c = Color(1.0, 0.65, 0.65)
	if _slow_t > 0.0:
		c = c * Color(0.7, 0.85, 1.0)
	visual.modulate = c


# ---------------- Saldırılar ----------------

func _fire(dir: Vector2) -> void:
	_spawn_bullet(dir)


func _burst() -> void:
	var n := maxi(data.burst_count, 1)
	var offset := randf() * TAU
	for i in n:
		_spawn_bullet(Vector2.from_angle(offset + TAU * float(i) / float(n)))


## Boss saldırıları için: yön + hız çarpanı
func fire_bullet(dir: Vector2, speed_mult: float = 1.0) -> void:
	if Game.current == null:
		return
	var b := Pools.spawn(BULLET_SCENE, Game.current.projectiles_root) as EnemyBullet
	b.fire(global_position + dir * (radius * 0.8), dir, data.projectile_speed * speed_mult, data.projectile_damage * _damage_mult)


func _spawn_bullet(dir: Vector2) -> void:
	if Game.current == null:
		return
	var b := Pools.spawn(BULLET_SCENE, Game.current.projectiles_root) as EnemyBullet
	b.fire(global_position + dir * (radius + 6.0), dir, data.projectile_speed, data.projectile_damage * _damage_mult)
	# Tehlike 2: tükürükler hedefe düşüp asit gölü bırakır (elit halka saldırısı hariç)
	if data.behavior == EnemyData.Behavior.SHOOTER and RunState.danger_rules().has("acid_pool"):
		var player := Game.get_player()
		if player:
			b.land_at(player.global_position.distance_to(global_position) + 30.0)


func _explode(player: Player) -> void:
	var r := data.explode_radius if data.explode_radius > 0.0 else 110.0
	if player.global_position.distance_to(global_position) < r + player.hit_radius:
		player.take_damage(data.explode_damage * _damage_mult)
	Fx.explosion(global_position, r)
	Events.screen_shake_requested.emit(0.3, 0.2)
	die()


# ---------------- Hasar ----------------

## Vuruş al. Öldüyse true.
func take_hit(info: HitInfo, flash: bool = true) -> bool:
	if not is_alive:
		return false
	hp -= info.amount
	if info.source != &"":
		last_hit_source = info.source
	if flash and _state != AiState.ARMED:
		visual.hit_flash()
	if info.knockback > 0.0:
		_knockback += info.direction * info.knockback * (1.0 - _knockback_resistance) * 6.0
	Fx.damage_number(global_position, info.amount, info.is_crit)
	if info.is_crit:
		Fx.crit(global_position)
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
	Synergy.on_enemy_died(self, _burn_t > 0.0)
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
	if brain:
		brain.draw(self)   # boss uyarıları (can barı HUD'da)
		return
	if not is_elite():
		return
	if _state == AiState.WINDUP:
		draw_line(Vector2.ZERO, _charge_dir * 320.0, Color(1, 0.2, 0.25, 0.35), radius * 1.6, true)
	var w := radius * 2.2
	var y := -radius * 1.75 - 16.0
	draw_rect(Rect2(-w * 0.5 - 3, y - 3, w + 6, 14), Color("2b1d2e"))
	draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 8), Color("ff4f5e"))
