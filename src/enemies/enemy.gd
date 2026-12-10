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
var mutant: bool = false    ## Tehlike 6: mutant (mor aura, güçlü, fazladan malzeme)
var brain: BossBrain   ## yalnızca boss'larda
var last_hit_source: StringName = &""   ## son vuran kaynak (öldürme sayaçları: yakın/ateşli/taret)

var _damage_mult: float = 1.0
var _knockback: Vector2 = Vector2.ZERO
var _knockback_resistance: float = 0.0
var _attack_timer: float = 0.0
var _contact_cd: float = 0.0   ## bu zombinin bir sonraki temas vuruşuna kalan süre
var spawn_frame: int = 0       ## doğduğu fizik karesi (denge ölçümü: öldürme süresi)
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
var _poison_dps: float = 0.0
var _poison_t: float = 0.0
# Yeni türler: çığlıkçı hızlandırması, hayalet fazı, sülük yapışması
var _haste: float = 0.0
var _haste_t: float = 0.0
var phased: bool = false          ## hayalet: içinden geçilir, hasar almaz
var _phase_t: float = 0.0
var attached: bool = false        ## sülük: oyuncuya yapıştı
var _attach_offset: Vector2 = Vector2.ZERO
var _leech_t: float = 0.0
var _block_ms: int = 0
var _lunge_cd: float = 2.0

@onready var visual: ZombieVisual = $Visual
@onready var shape: CollisionShape2D = $CollisionShape2D


func setup(p_data: EnemyData, hp_multiplier: float, damage_multiplier: float, speed_multiplier: float = 1.0) -> void:
	data = p_data
	revived = false
	mutant = false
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
	_contact_cd = 0.0
	spawn_frame = Engine.get_physics_frames()
	_state = AiState.MOVE
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	visual.species = data.species
	visual.radius = radius
	visual.main_color = data.color
	visual.outline_width = data.outline_width
	visual.scale = Vector2.ONE
	visual.flash = 0.0
	(shape.shape as CircleShape2D).radius = radius
	_haste_t = 0.0
	phased = false
	_phase_t = randf_range(1.5, 3.0)
	attached = false
	visual.scream = 0.0
	if brain:
		brain.on_removed()
	brain = BossBrain.create(data.boss_kind, self) if data.behavior == EnemyData.Behavior.BOSS else null
	_lunge_cd = randf_range(1.0, 2.5)
	queue_redraw()


## Boyutu değiştirir (sonsuz boss büyümesi): çarpışma, görsel ve kütle birlikte
func resize(r: float) -> void:
	radius = r
	mass = pow(radius / 20.0, 2.0)
	visual.radius = radius
	(shape.shape as CircleShape2D).radius = radius
	queue_redraw()


func on_spawn() -> void:
	is_alive = true
	_knockback = Vector2.ZERO
	_bleed_t = 0.0
	_burn_t = 0.0
	_slow_t = 0.0
	_poison_t = 0.0
	_dot_timer = 0.0
	visual.modulate = Color.WHITE
	separation = Vector2.ZERO
	if not active.has(self):
		active.append(self)


func on_despawn() -> void:
	if brain:
		brain.on_removed()
	_detach()
	is_alive = false
	active.erase(self)


func _exit_tree() -> void:
	active.erase(self)


## Elit ya da boss (ölüm patlaması, yeniden kalkmama vb. için)
## Tehlike 6: mutant yap (can/hız/hasar artar, aura çizilir)
func make_mutant(hp_mult: float, speed_mult: float, dmg_mult: float) -> void:
	mutant = true
	max_hp *= hp_mult
	hp = max_hp
	speed *= speed_mult
	_damage_mult *= dmg_mult
	contact_damage *= dmg_mult
	queue_redraw()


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
	if _bleed_t > 0.0 or _burn_t > 0.0 or _slow_t > 0.0 or _poison_t > 0.0:
		_tick_status(delta)
		if not is_alive:
			return

	if EndlessCurse.regen > 0.0 and hp < max_hp and brain == null:   # sonsuz lanet: yenilenme
		hp = minf(hp + max_hp * EndlessCurse.regen * delta, max_hp)
	if attached:
		_tick_leech(delta, player)
		return
	var move: Vector2
	match data.behavior:
		EnemyData.Behavior.SCREAMER:
			move = _ai_screamer(delta, dir, dist)
		EnemyData.Behavior.DOG:
			move = _ai_dog(delta, dir, dist)
		EnemyData.Behavior.GHOST:
			_tick_ghost(delta)
			move = dir * speed
		EnemyData.Behavior.SHOOTER:
			move = _ai_shooter(delta, dir, dist)
		EnemyData.Behavior.KAMIKAZE:
			move = _ai_kamikaze(delta, dir, dist, player)
		EnemyData.Behavior.ELITE:
			move = _ai_elite(delta, dir, dist)
		EnemyData.Behavior.BOSS:
			move = brain.update(delta, dir, dist, player)
		EnemyData.Behavior.CHASER, EnemyData.Behavior.SPLITTER:
			move = _ai_lunge(delta, dir, dist)
		_:
			move = dir * speed

	if not is_alive:   # patlamış olabilir
		return
	if _slow_t > 0.0:
		move *= 1.0 - _slow
	if light_slow != null and light_slow.is_lit(global_position):
		move *= 0.5
	if _haste_t > 0.0:
		_haste_t -= delta
		move *= 1.0 + _haste
	global_position += (move + _knockback + separation) * delta
	if not MapProp.active.is_empty() and not phased:
		global_position = MapProp.resolve(global_position, radius)
	if not Barricade.active.is_empty() and not phased:
		_resolve_barricades(delta)
	global_position = arena.clamp_inside(global_position, radius)
	if absf(move.x) > 1.0:
		visual.set_facing(move.x)

	if contact_damage > 0.0 and dist < radius + player.hit_radius and not (brain and brain.is_airborne()) and not phased:
		if data.behavior == EnemyData.Behavior.LEECH:
			_attach(player)
		elif _contact_cd <= 0.0 and (player.contact_ready() or player.god_mode):
			# Her zombi kendi aralığıyla vurur: etrafı saran kalabalık gerçekten tehlikeli
			_contact_cd = RunState.get_config().contact_hit_cooldown * randf_range(0.9, 1.1)
			player.damage_tag = "elit" if is_elite() else "temas"
			player.take_damage_from(contact_damage, global_position, true)
	_contact_cd -= delta


# ---------------- Yeni türler ----------------

## Koşan/sürünen/kokuşmuş: oyuncuya çok yaklaşınca kısa bir atılma yapar (hızla yanından sıyrılıp geçmek
## cezasız kalmasın). Kısa bir çömelme (gövde parlar) uyarı verir. İlk dalgalarda yok, sıklığı dalgayla artar.
func _ai_lunge(delta: float, dir: Vector2, dist: float) -> Vector2:
	var cfg := RunState.get_config()
	if RunState.wave < cfg.lunge_from_wave:
		return dir * speed
	_lunge_cd -= delta
	if _state == AiState.CHARGE:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = AiState.MOVE
			_lunge_cd = cfg.lunge_cooldown * EndlessCurse.lunge_mult * randf_range(0.8, 1.3)
		return _charge_dir * speed * cfg.lunge_speed_mult
	if _state == AiState.WINDUP:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = AiState.CHARGE
			_state_timer = cfg.lunge_time
			_charge_dir = dir
			DangerLog.once("lunge", "[Vlys] Zombi atıldı")
		return dir * speed * 0.35
	if _lunge_cd <= 0.0 and dist < cfg.lunge_range + radius:
		_state = AiState.WINDUP
		_state_timer = 0.16
		visual.hit_flash(0.16)
		return dir * speed * 0.35
	return dir * speed


## Çığlıkçı: mesafe korur, aralıklarla bağırıp çevresindeki zombileri hızlandırır
func _ai_screamer(delta: float, dir: Vector2, dist: float) -> Vector2:
	var pref := data.preferred_distance if data.preferred_distance > 0.0 else 300.0
	if _state == AiState.WINDUP:
		_state_timer -= delta
		visual.scream = clampf(1.0 - _state_timer / 0.8, 0.0, 1.0)
		visual.queue_redraw()
		if _state_timer <= 0.0:
			_state = AiState.MOVE
			visual.scream = 0.0
			for e in Combat.enemies_in_circle(global_position, 290.0):
				if e != self and not e.is_boss():
					e.add_haste(0.45, 4.0)
			RingFx.spawn(global_position, 290.0, Color("ff6ad8"))
			DangerLog.once("scream", "[Vlys] Çığlıkçı bağırdı")
			Sfx.play(&"scream")
		return Vector2.ZERO
	_attack_timer -= delta
	if _attack_timer <= 0.0 and dist < 750.0:
		_state = AiState.WINDUP
		_state_timer = 0.8
		_attack_timer = data.attack_cooldown * randf_range(0.85, 1.15)
	if dist > pref + 50.0:
		return dir * speed
	if dist < pref - 50.0:
		return -dir * speed * 0.8
	return dir.orthogonal() * _strafe_sign * speed * 0.4


## Zombi köpek: yaklaşınca kısa sıçrama (atılma)
func _ai_dog(delta: float, dir: Vector2, dist: float) -> Vector2:
	_attack_timer -= delta
	if _state == AiState.CHARGE:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = AiState.MOVE
			_attack_timer = data.attack_cooldown
		return _charge_dir * speed * 2.3
	if _attack_timer <= 0.0 and dist < 170.0:
		_state = AiState.CHARGE
		_state_timer = 0.28
		_charge_dir = dir
		DangerLog.once("dog", "[Vlys] Köpek atıldı")
		Sfx.play(&"bark", 0.0, 1.0, 0.15)
	return dir * speed


## Hayalet: görünür / faz (içinden geçilir, hasar almaz) arasında gidip gelir
func _tick_ghost(delta: float) -> void:
	_phase_t -= delta
	if _phase_t <= 0.0:
		phased = not phased
		_phase_t = 1.4 if phased else randf_range(2.2, 3.0)
		_update_tint()
		if phased:
			DangerLog.once("ghost", "[Vlys] Hayalet faza geçti")


func add_haste(amount: float, duration: float) -> void:
	_haste = maxf(_haste if _haste_t > 0.0 else 0.0, amount)
	_haste_t = maxf(_haste_t, duration)


## Sülük: oyuncuya yapışır, yavaşlatır ve saniyede bir hasar verir. Yakın dövüş veya kaçış söker.
func _attach(player: Player) -> void:
	if attached:
		return
	attached = true
	_attach_offset = (global_position - player.global_position).limit_length(22.0)
	_leech_t = 0.0
	player.leeches += 1
	DangerLog.once("leech", "[Vlys] Sülük yapıştı")


func _detach() -> void:
	if not attached:
		return
	attached = false
	var p := Game.get_player()
	if p:
		p.leeches = maxi(p.leeches - 1, 0)
		_knockback = (global_position - p.global_position).normalized() * 160.0


func _tick_leech(delta: float, player: Player) -> void:
	if player.is_dead or (player.actions and player.actions.dash_velocity() != Vector2.ZERO):
		_detach()
		return
	global_position = player.global_position + _attach_offset
	_leech_t += delta
	if _leech_t >= 1.0:
		_leech_t = 0.0
		player.damage_tag = "sülük"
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

func add_poison(dps: float, duration: float) -> void:
	_poison_dps = maxf(_poison_dps if _poison_t > 0.0 else 0.0, dps)
	_poison_t = maxf(_poison_t, duration)
	_update_tint()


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
	_poison_t = maxf(_poison_t - delta, 0.0)
	_dot_timer += delta
	if _dot_timer >= 0.5:
		_dot_timer -= 0.5
		var dmg := (_bleed_dps if _bleed_t > 0.0 else 0.0) + (_burn_dps if _burn_t > 0.0 else 0.0) + (_poison_dps if _poison_t > 0.0 else 0.0)
		if dmg > 0.0:
			var info := HitInfo.new()
			info.amount = maxi(1, roundi(dmg * 0.5))
			take_hit(info, false)
	if is_alive:
		_update_tint()


func _update_tint() -> void:
	var c := Color.WHITE
	if _poison_t > 0.0:
		c = Color(0.65, 1.0, 0.55)
	if _burn_t > 0.0:
		c = Color(1.0, 0.72, 0.5)
	elif _bleed_t > 0.0:
		c = Color(1.0, 0.65, 0.65)
	if _slow_t > 0.0:
		c = c * Color(0.7, 0.85, 1.0)
	if phased:
		c.a = 0.28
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
		player.damage_tag = "şişko"
		player.take_damage(data.explode_damage * _damage_mult)
	Fx.explosion(global_position, r)
	Events.screen_shake_requested.emit(0.3, 0.2)
	die()


# ---------------- Hasar ----------------

## Vuruş al. Öldüyse true.
func take_hit(info: HitInfo, flash: bool = true) -> bool:
	if not is_alive or phased:
		return false
	if data.behavior == EnemyData.Behavior.SHIELD and info.direction != Vector2.ZERO:
		var p := Game.get_player()
		if p and info.direction.dot((p.global_position - global_position).normalized()) < -0.35:
			info.amount = maxi(1, roundi(info.amount * 0.25))   # kalkan önden gelen hasarı keser
			if Time.get_ticks_msec() - _block_ms > 600:
				_block_ms = Time.get_ticks_msec()
				Fx.text(global_position + Vector2(0, -50), tr("HUD_BLOCK"), Color("a8c8e8"))
				DangerLog.once("riot", "[Vlys] Kalkan engelledi")
				Sfx.play(&"shield")
	if attached:
		if info.source == &"melee":
			_detach()
		else:
			info.amount = maxi(1, roundi(info.amount * 0.5))
	if brain:
		info.amount = maxi(1, roundi(info.amount * brain.damage_taken_mult()))
	var adapt := Adaptation.mult(info.source)   # sonsuz uyum: build'in ana hasar kaynağına direnç
	if adapt < 1.0:
		info.amount = maxi(1, roundi(info.amount * adapt))
	Adaptation.record(info.source, minf(float(info.amount), maxf(hp, 0.0)))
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
	RunState.kills_by_type[String(data.id)] = int(RunState.kills_by_type.get(String(data.id), 0)) + 1
	if data.split_into != null:
		# Fizik geri çağrısı (mermi isabeti) içinde yeni Area2D eklenemez: ertele
		_spawn_splits.call_deferred(data.split_into, data.split_count, global_position)
	Events.enemy_killed.emit(self, global_position)
	Synergy.on_enemy_died(self, _burn_t > 0.0)
	if _poison_t > 0.0:
		_spread_poison.call_deferred(global_position, _poison_dps, _poison_t + 1.0)
	var drop := data.drop_chance
	if data.material_drop <= 3:   # sıradan zombi: ihtimal dalgayla azalır (1. dalga %100)
		drop *= RunState.get_config().material_drop_chance(RunState.wave) * WaveManager.drop_scale
	if mutant:   # risk = ödül: mutant her zaman ve fazladan malzeme bırakır
		drop = 1.0
	if Game.current and randf() < drop:
		MaterialPickup.drop(global_position, data.material_drop + (1 if mutant else 0), MATERIAL_SCENE, Game.current.pickups_root)
	Pools.despawn(self)


## Kimyager zinciri: zehirli zombi ölünce zehir en yakın 2 zombiye sıçrar
static func _spread_poison(at: Vector2, dps: float, duration: float) -> void:
	var near := Combat.enemies_in_circle(at, 170.0)
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	var n := 0
	for e in near:
		e.add_poison(dps * 0.8, minf(duration, 4.0))   # zehirliyse süresini tazeler
		n += 1
		if n >= 2:
			break
	if n > 0:
		DangerLog.once("poison_chain", "[Vlys] Zehir sıçradı")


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
		brain.draw_all(self)   # boss uyarıları (can barı HUD'da)
		return
	if mutant:   # Tehlike 6: gövdenin altında mor zehirli aura
		draw_set_transform(Vector2(0, radius * 0.55), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, radius * 1.55, Color(0.7, 0.2, 1.0, 0.22))
		draw_circle(Vector2.ZERO, radius * 1.15, Color(0.8, 0.35, 1.0, 0.3))
		draw_arc(Vector2.ZERO, radius * 1.55, 0.0, TAU, 28, Color(0.85, 0.45, 1.0, 0.85), 3.0, true)
		draw_set_transform(Vector2.ZERO)
	if not is_elite():
		return
	if _state == AiState.WINDUP:
		draw_line(Vector2.ZERO, _charge_dir * 320.0, Color(1, 0.2, 0.25, 0.35), radius * 1.6, true)
	var w := radius * 2.2
	var y := -radius * 1.75 - 16.0
	draw_rect(Rect2(-w * 0.5 - 3, y - 3, w + 6, 14), Color("2b1d2e"))
	draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 8), Color("ff4f5e"))
