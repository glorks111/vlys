class_name ApexBrain
extends BossBrain
## 20. dalga final boss'u: KIYAMET LORDU (Apex Abomination) — yüksek hız. Önceki boss'ların karışımı:
## - Sıçrama: oyuncunun olduğu yere 1 sn kırmızı daire, zıplar, iner: geniş şok dalgası + mermi halkası
## - Kıyamet dalgası: 1 sn çevresinde uyarı, sonra 360° mermi + etrafına asit gölleri
## - Hücum (İtfaiyeci'den): kırmızı şerit, ardından hızlı koşu
## - Satırlar (Kasap'tan): 3 yöne bumerang
## - Tehlike 4-5: canı %50'nin altına inince savaşın ortasında bir klonunu çağırır (%40 canla)
## - %50 altında öfkelenir: saldırılar sıklaşır

enum S { CHASE, LEAP_WINDUP, LEAP_AIR, NOVA_WINDUP, CHARGE_WINDUP, CHARGE, THROW_WINDUP, RECOVER }

const LEAP_RADIUS := 230.0
const NOVA_RADIUS := 170.0
const AIR_TIME := 0.7
const POOL := {"acid_pool": {"duration": 5.0, "damage": 2.5, "radius": 58.0}}

var _s: S = S.CHASE
var _t: float = 0.0
var _cd: float = 1.8
var _attack: int = 0
var _from: Vector2
var _to: Vector2
var _dir: Vector2 = Vector2.RIGHT
var _lane: float = 600.0
var _cloned: bool = false


func tick(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("apex")
		_try_clone()
	var mult := 0.75 if enraged else 1.0
	_t -= delta
	match _s:
		S.CHASE:
			_cd -= delta
			if _cd <= 0.0:
				_next_attack(dir, dist, player)
			return dir * enemy.speed
		S.LEAP_WINDUP:
			_to = _to.lerp(player.global_position, 1.0 - exp(-1.5 * delta))
			enemy.visual.scale = Vector2(1.0 + (TELEGRAPH - _t) * 0.25, 1.0 - (TELEGRAPH - _t) * 0.2)
			if _t <= 0.0:
				enemy.visual.scale = Vector2.ONE
				_s = S.LEAP_AIR
				_t = AIR_TIME
				_from = enemy.global_position
			return Vector2.ZERO
		S.LEAP_AIR:
			var k := 1.0 - clampf(_t / AIR_TIME, 0.0, 1.0)
			enemy.global_position = _from.lerp(_to, k)
			enemy.visual.lift = sin(k * PI) * 160.0
			if _t <= 0.0:
				enemy.visual.lift = 0.0
				_land()
			return Vector2.ZERO
		S.NOVA_WINDUP:
			enemy.visual.flash = 0.4 + 0.4 * sin(_t * 34.0)
			if _t <= 0.0:
				enemy.visual.flash = 0.0
				hit_player_in(enemy.global_position, NOVA_RADIUS, enemy.data.contact_damage * 1.4)
				ring(28 if enraged else 22, 0.8)
				for i in 6:
					var arena := Game.get_arena()
					var p := enemy.global_position + Vector2.from_angle(TAU * i / 6.0 + randf()) * randf_range(160.0, 300.0)
					AcidPool.spawn(arena.clamp_inside(p, 40.0) if arena else p, POOL)
				RingFx.spawn(enemy.global_position, NOVA_RADIUS * 2.0, Color("8fe03a"))
				Sfx.play(&"splat", 0.0, 0.6)
				Events.screen_shake_requested.emit(0.5, 0.3)
				_recover(0.7 * mult)
			return Vector2.ZERO
		S.CHARGE_WINDUP:
			enemy.visual.flash = 0.4 + 0.4 * sin(_t * 36.0)
			if _t > TELEGRAPH * 0.45:
				_dir = _dir.slerp(dir, 1.0 - exp(-5.0 * delta))
			_lane = minf(distance_to_edge(enemy.global_position, _dir, enemy.radius), 700.0)
			if _t <= 0.0:
				enemy.visual.flash = 0.0
				_s = S.CHARGE
				_t = _lane / (enemy.speed * 4.5)
			return Vector2.ZERO
		S.CHARGE:
			if player and enemy.global_position.distance_to(player.global_position) < enemy.radius + player.hit_radius + 6.0:
				hit_player_in(enemy.global_position, enemy.radius + 6.0, enemy.data.contact_damage * 1.6)
				_recover(0.6 * mult)
				return Vector2.ZERO
			if _t <= 0.0:
				_recover(0.6 * mult)
			return _dir * enemy.speed * 4.5
		S.THROW_WINDUP:
			if _t > TELEGRAPH * 0.4:
				_dir = _dir.slerp(dir, 1.0 - exp(-6.0 * delta))
			if _t <= 0.0:
				throw_cleavers([_dir.rotated(-0.45), _dir, _dir.rotated(0.45)], 520.0, 660.0)
				_recover(0.5 * mult)
			return Vector2.ZERO
		S.RECOVER:
			if _t <= 0.0:
				_s = S.CHASE
				_cd = randf_range(0.9, 1.5) * mult * cd_mult()
			return dir * enemy.speed * 0.35
	return dir * enemy.speed


func _next_attack(dir: Vector2, dist: float, player: Player) -> void:
	_attack += 1
	match _attack % 4:
		0:
			_s = S.NOVA_WINDUP
			_t = TELEGRAPH
		1:
			_s = S.LEAP_WINDUP
			_t = TELEGRAPH
			_to = player.global_position
		2:
			if dist < 900.0:
				_s = S.CHARGE_WINDUP
				_t = TELEGRAPH
				_dir = dir
				_lane = distance_to_edge(enemy.global_position, _dir, enemy.radius)
			else:
				_s = S.LEAP_WINDUP
				_t = TELEGRAPH
				_to = player.global_position
		3:
			_s = S.THROW_WINDUP
			_t = TELEGRAPH
			_dir = dir


func _recover(t: float) -> void:
	_s = S.RECOVER
	_t = t


func _land() -> void:
	hit_player_in(enemy.global_position, LEAP_RADIUS, enemy.data.contact_damage * 1.8)
	Fx.explosion(enemy.global_position, LEAP_RADIUS * 0.8)
	RingFx.spawn(enemy.global_position, LEAP_RADIUS * 1.6, Color(1.0, 0.45, 0.3))
	Events.screen_shake_requested.emit(0.7, 0.4)
	Sfx.play(&"explosion", 0.0, 0.7)
	ring(18 if enraged else 14, 1.0)
	_recover(0.8 * (0.75 if enraged else 1.0))
	log_once("leap", "[Vlys] Kıyamet Lordu şok dalgası")


## Tehlike 4-5: savaşın ortasında klonunu çağırır (bir kez; klonlar klon çağırmaz)
func _try_clone() -> void:
	if _cloned or is_clone or RunState.danger < 4 or Game.current == null:
		return
	_cloned = true
	var wm := Game.current.wave_manager
	var arena := Game.get_arena()
	var at := enemy.global_position + Vector2.from_angle(randf() * TAU) * 260.0
	if arena:
		at = arena.clamp_inside(at, enemy.radius)
	var clone := wm.spawn_boss(enemy.data, at, 0.4, mutations, name_key, true)
	if clone and clone.brain:
		clone.brain.enraged = true
		clone.visual.main_color = enemy.visual.main_color.lerp(Color("4a1a8a"), 0.4)
	Fx.text(at + Vector2(0, -enemy.radius * 2.0), TranslationServer.translate("BOSS_CLONE_SPAWN"), Color("c060ff"), true)
	RingFx.spawn(at, enemy.radius * 2.5, Color("c060ff"))
	print("[Vlys] Kıyamet Lordu klonunu çağırdı")


func is_airborne() -> bool:
	return _s == S.LEAP_AIR


func _threats(out: Array[Vector3]) -> void:
	var p := enemy.global_position
	match _s:
		S.LEAP_WINDUP, S.LEAP_AIR:
			out.append(Vector3(_to.x, _to.y, LEAP_RADIUS))
		S.NOVA_WINDUP:
			out.append(Vector3(p.x, p.y, NOVA_RADIUS))
		S.CHARGE_WINDUP, S.CHARGE:
			lane_threats(out, p, _dir, _lane, enemy.radius * 1.8)
		S.THROW_WINDUP:
			for a in [-0.45, 0.0, 0.45]:
				lane_threats(out, p, _dir.rotated(a), 520.0, 44.0)


func draw(ci: CanvasItem) -> void:
	match _s:
		S.LEAP_WINDUP:
			BossBrain.draw_warning(ci, to_local(_to), LEAP_RADIUS, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
		S.LEAP_AIR:
			BossBrain.draw_warning(ci, to_local(_to), LEAP_RADIUS, 1.0)
		S.NOVA_WINDUP:
			BossBrain.draw_warning(ci, Vector2.ZERO, NOVA_RADIUS, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0), Color(0.6, 1.0, 0.2))
			BossBrain.draw_warning(ci, Vector2.ZERO, NOVA_RADIUS, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
		S.CHARGE_WINDUP:
			BossBrain.draw_lane(ci, Vector2.ZERO, _dir, _lane, enemy.radius * 1.8, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
		S.THROW_WINDUP:
			var k := 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0)
			for a in [-0.45, 0.0, 0.45]:
				BossBrain.draw_lane(ci, Vector2.ZERO, _dir.rotated(a), 520.0, 44.0, k)
