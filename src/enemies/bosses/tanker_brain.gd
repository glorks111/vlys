class_name TankerBrain
extends BossBrain
## 4. dalga boss'u: ZIRHLI İTFAİYECİ (The Tanker) — orta hız
## - Hücum: 1 sn yerde kırmızı şerit, sonra şerit boyunca duvara kadar koşar. Duvara/engele çarpınca
##   1,5 sn sersemler (bu sırada %35 fazla hasar alır: vurma fırsatı). Yolundaki oyuncuyu ezer.
## - Balta savurma: oyuncu yakındaysa 1 sn çevresinde kırmızı daire, sonra geniş darbe.
## - %50 altında öfkelenir: hücumlar ikişer gelir, çarpınca etrafa enkaz (mermi halkası) saçar.

enum S { CHASE, CHARGE_WINDUP, CHARGE, STUN, AXE_WINDUP, RECOVER }

const CHARGE_SPEED := 5.2
const AXE_RADIUS := 190.0
const STUN_TIME := 1.5

var _s: S = S.CHASE
var _t: float = 0.0
var _cd: float = 2.2
var _dir: Vector2 = Vector2.RIGHT
var _lane: float = 600.0
var _last_pos: Vector2
var _charges_left: int = 0
var _hit_this_charge: bool = false


func tick(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("tanker")
	_t -= delta
	match _s:
		S.CHASE:
			_cd -= delta
			if _cd <= 0.0:
				if dist < AXE_RADIUS + 40.0 and randf() < 0.6:
					_s = S.AXE_WINDUP
					_t = TELEGRAPH
				else:
					_charges_left = 2 if enraged else 1
					_begin_charge(dir)
			return dir * enemy.speed
		S.CHARGE_WINDUP:
			enemy.visual.flash = 0.4 + 0.4 * sin(_t * 36.0)
			if _t > TELEGRAPH * 0.45:   # ilk yarıda hâlâ nişan alır, sonra kilitlenir
				_dir = _dir.slerp(dir, 1.0 - exp(-5.0 * delta))
			_lane = distance_to_edge(enemy.global_position, _dir, enemy.radius)
			if _t <= 0.0:
				_s = S.CHARGE
				_t = 2.5
				enemy.visual.flash = 0.0
				_last_pos = enemy.global_position
				_hit_this_charge = false
				Sfx.play(&"boss_roar", -6.0, 1.2)
			return Vector2.ZERO
		S.CHARGE:
			# ezme
			if not _hit_this_charge and player and enemy.global_position.distance_to(player.global_position) < enemy.radius + player.hit_radius + 6.0:
				_hit_this_charge = true
				player.damage_tag = "boss"
				player.take_damage_from(enemy.data.contact_damage * 1.5 * enemy.damage_multiplier(), enemy.global_position)
			var moved := enemy.global_position.distance_to(_last_pos)
			_last_pos = enemy.global_position
			if (_t < 2.4 and moved < enemy.speed * CHARGE_SPEED * delta * 0.35) or _t <= 0.0:
				_crash()
				return Vector2.ZERO
			return _dir * enemy.speed * CHARGE_SPEED
		S.STUN:
			if _t <= 0.0:
				_charges_left -= 1
				if _charges_left > 0:
					_begin_charge(dir)
				else:
					_s = S.CHASE
					_cd = randf_range(1.4, 2.2) * cd_mult()
			return Vector2.ZERO
		S.AXE_WINDUP:
			enemy.visual.scale = Vector2.ONE * (1.0 + (TELEGRAPH - _t) * 0.12)
			if _t <= 0.0:
				enemy.visual.scale = Vector2.ONE
				hit_player_in(enemy.global_position, AXE_RADIUS, enemy.data.contact_damage * 1.4)
				Fx.explosion(enemy.global_position, AXE_RADIUS * 0.8)
				RingFx.spawn(enemy.global_position, AXE_RADIUS, Color(1, 0.4, 0.3))
				Sfx.play(&"swing_heavy", 0.0, 0.6)
				Events.screen_shake_requested.emit(0.45, 0.3)
				_s = S.RECOVER
				_t = 0.7
			return Vector2.ZERO
		S.RECOVER:
			if _t <= 0.0:
				_s = S.CHASE
				_cd = randf_range(1.2, 2.0) * cd_mult()
			return dir * enemy.speed * 0.3
	return dir * enemy.speed


func _begin_charge(dir: Vector2) -> void:
	_s = S.CHARGE_WINDUP
	_t = TELEGRAPH
	_dir = dir
	_lane = distance_to_edge(enemy.global_position, _dir, enemy.radius)


## Duvara/engele çarptı: sersemler
func _crash() -> void:
	_s = S.STUN
	_t = STUN_TIME
	Fx.explosion(enemy.global_position + _dir * enemy.radius, enemy.radius)
	Events.screen_shake_requested.emit(0.6, 0.35)
	Sfx.play(&"car_crash", -2.0)
	if enraged:
		ring(14, 0.85)
	log_once("stun", "[Vlys] İtfaiyeci duvara çarptı, sersemledi")


## Sersemken fazla hasar alır (Enemy.take_hit sorar)
func damage_taken_mult() -> float:
	return 1.35 if _s == S.STUN else 1.0


func _threats(out: Array[Vector3]) -> void:
	var p := enemy.global_position
	match _s:
		S.CHARGE_WINDUP, S.CHARGE:
			lane_threats(out, p, _dir, _lane, enemy.radius * 1.8)
		S.AXE_WINDUP:
			out.append(Vector3(p.x, p.y, AXE_RADIUS))


func draw(ci: CanvasItem) -> void:
	match _s:
		S.CHARGE_WINDUP:
			BossBrain.draw_lane(ci, Vector2.ZERO, _dir, _lane, enemy.radius * 1.8, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
		S.AXE_WINDUP:
			BossBrain.draw_warning(ci, Vector2.ZERO, AXE_RADIUS, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
		S.STUN:
			# başının üstünde dönen yıldızlar
			var t := Time.get_ticks_msec() * 0.006
			for i in 3:
				var p := Vector2(0, -enemy.radius * 2.3) + Vector2.from_angle(t + TAU * i / 3.0) * Vector2(enemy.radius * 0.6, enemy.radius * 0.2)
				ci.draw_circle(p, 7.0, Color("1c1418"))
				ci.draw_circle(p, 5.0, Color("ffe45c"))
