class_name ButcherBrain
extends BossBrain
## 12. dalga boss'u: KASAP ŞEFİ (The Butcher) — hızlı
## - Satır fırlatma: 1 sn boyunca 3 yönde kırmızı şerit, sonra dev satırlar bumerang gibi gidip geri döner
##   (dönüşte de keser: oyuncu iki kez kaçmalı).
## - Doğrama: oyuncu yakınsa 1 sn önünde yarım daire uyarı, sonra ileri atılıp geniş kesik.
## - %50 altında öfkelenir: kırmızı parlar, hareket hızı %30 artar, satırları art arda iki kez atar.

enum S { CHASE, THROW_WINDUP, THROWN, CHOP_WINDUP, CHOP, RECOVER }

const FAN := 0.42          ## satırlar arası açı (rad)
const REACH := 560.0
const CHOP_RADIUS := 210.0

var _s: S = S.CHASE
var _t: float = 0.0
var _cd: float = 1.6
var _aim: Vector2 = Vector2.RIGHT
var _throws_left: int = 0
var _glow: float = 0.0


func _move_speed() -> float:
	return enemy.speed * (1.3 if enraged else 1.0)


func tick(delta: float, dir: Vector2, dist: float, _player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("butcher")
	if enraged:   # kırmızı nabız
		_glow += delta
		enemy.visual.flash = 0.18 + 0.18 * sin(_glow * 9.0)
	_t -= delta
	match _s:
		S.CHASE:
			_cd -= delta
			if _cd <= 0.0:
				if dist < CHOP_RADIUS + 60.0 and randf() < 0.55:
					_s = S.CHOP_WINDUP
					_t = TELEGRAPH
					_aim = dir
				else:
					_throws_left = 2 if enraged else 1
					_begin_throw(dir)
			return dir * _move_speed()
		S.THROW_WINDUP:
			if _t > TELEGRAPH * 0.4:
				_aim = _aim.slerp(dir, 1.0 - exp(-6.0 * delta))
			if _t <= 0.0:
				throw_cleavers([_aim.rotated(-FAN), _aim, _aim.rotated(FAN)], REACH, 700.0 if enraged else 620.0)
				_s = S.THROWN
				_t = 4.0
			return Vector2.ZERO
		S.THROWN:
			# satırlar dönene kadar yavaşça yaklaşır
			if not cleavers_out() or _t <= 0.0:
				_throws_left -= 1
				if _throws_left > 0:
					_begin_throw(dir)
				else:
					_s = S.CHASE
					_cd = randf_range(1.0, 1.8) * cd_mult()
			return dir * _move_speed() * 0.45
		S.CHOP_WINDUP:
			_aim = _aim.slerp(dir, 1.0 - exp(-2.0 * delta))
			if _t <= 0.0:
				_s = S.CHOP
				_t = 0.22
				Sfx.play(&"swing_heavy", 0.0, 0.8)
			return Vector2.ZERO
		S.CHOP:
			if _t <= 0.0:
				_chop_hit()
				_s = S.RECOVER
				_t = 0.6
			return _aim * _move_speed() * 3.0
		S.RECOVER:
			if _t <= 0.0:
				_s = S.CHASE
				_cd = randf_range(1.0, 1.6) * cd_mult()
			return dir * _move_speed() * 0.3
	return dir * _move_speed()


func _begin_throw(dir: Vector2) -> void:
	_s = S.THROW_WINDUP
	_t = TELEGRAPH
	_aim = dir


func _chop_hit() -> void:
	var p := Game.get_player()
	if p and not p.is_dead:
		var to_p := p.global_position - enemy.global_position
		if to_p.length() < CHOP_RADIUS + p.hit_radius and (to_p.length() < enemy.radius or absf(_aim.angle_to(to_p)) < PI * 0.5):
			p.damage_tag = "boss"
			p.take_damage_from(enemy.data.contact_damage * 1.7 * enemy.damage_multiplier(), enemy.global_position)
	Fx.explosion(enemy.global_position + _aim * CHOP_RADIUS * 0.5, CHOP_RADIUS * 0.45)
	Events.screen_shake_requested.emit(0.4, 0.25)


func _threats(out: Array[Vector3]) -> void:
	var p := enemy.global_position
	match _s:
		S.THROW_WINDUP:
			for a in [-FAN, 0.0, FAN]:
				lane_threats(out, p, _aim.rotated(a), REACH, 44.0)
		S.CHOP_WINDUP, S.CHOP:
			var c := p + _aim * CHOP_RADIUS * 0.4
			out.append(Vector3(c.x, c.y, CHOP_RADIUS))


func draw(ci: CanvasItem) -> void:
	match _s:
		S.THROW_WINDUP:
			var k := 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0)
			for a in [-FAN, 0.0, FAN]:
				BossBrain.draw_lane(ci, Vector2.ZERO, _aim.rotated(a), REACH, 44.0, k)
		S.CHOP_WINDUP:
			var k := 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0)
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 17:
				pts.append(_aim.rotated(-PI * 0.5 + PI * i / 16.0) * CHOP_RADIUS)
			ci.draw_colored_polygon(pts, Color(BossBrain.WARN, 0.14 + 0.14 * k))
			pts.append(Vector2.ZERO)
			ci.draw_polyline(pts, Color(BossBrain.WARN, 0.85), 3.0, true)
	if enraged:
		ci.draw_circle(Vector2.ZERO, enemy.radius * 1.25, Color(1.0, 0.1, 0.1, 0.10 + 0.08 * sin(_glow * 9.0)))
