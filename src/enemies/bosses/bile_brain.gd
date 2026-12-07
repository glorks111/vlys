class_name BileBrain
extends BossBrain
## 8. dalga boss'u: ASİT KUSAN MUTANT (Bile Spitter) — yavaş
## - Asit bombası: havaya 5 bomba fırlatır. Düşecekleri yerler 1 sn önceden kırmızı/yeşil daireyle görünür;
##   düştükleri yerde 5 sn hasar veren zehir gölü kalır ve boss etrafına 3 koşan zombi kusar.
## - Kusma: oyuncuya doğru 1 sn uyarılı koni, sonra asit yelpazesi (mermi).
## - %50 altında öfkelenir: bombalar daha geniş alana ve daha sık düşer, ayak izinde asit kalır.

enum S { WALK, LOB_WINDUP, LOB_FLIGHT, SPRAY_WINDUP, RECOVER }

const BOMB_RADIUS := 72.0
const FLIGHT := 0.65
const POOL := {"acid_pool": {"duration": 5.0, "damage": 2.5, "radius": 66.0}}
const SPRAY_ANGLE := 0.55

var _s: S = S.WALK
var _t: float = 0.0
var _cd: float = 1.8
var _targets: Array[Vector2] = []
var _attack: int = 0
var _aim: Vector2 = Vector2.RIGHT
var _trail: float = 0.0


func tick(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("bile")
	if enraged:
		_trail -= delta
		if _trail <= 0.0:
			_trail = 1.0
			AcidPool.spawn(enemy.global_position + Vector2(0, enemy.radius * 0.5), {"acid_pool": {"duration": 4.0, "damage": 2.0, "radius": 52.0}})
	_t -= delta
	match _s:
		S.WALK:
			_cd -= delta
			if _cd <= 0.0:
				_attack += 1
				if _attack % 3 == 0 and dist < 520.0:
					_s = S.SPRAY_WINDUP
					_t = TELEGRAPH
					_aim = dir
				else:
					_begin_lob(player)
			return dir * enemy.speed
		S.LOB_WINDUP:
			enemy.visual.scale = Vector2(1.0 + (TELEGRAPH - _t) * 0.15, 1.0 - (TELEGRAPH - _t) * 0.1)
			if _t <= 0.0:
				enemy.visual.scale = Vector2.ONE
				_s = S.LOB_FLIGHT
				_t = FLIGHT
				Sfx.play(&"throw", 0.0, 0.6)
			return Vector2.ZERO
		S.LOB_FLIGHT:
			if _t <= 0.0:
				_land()
			return Vector2.ZERO
		S.SPRAY_WINDUP:
			_aim = _aim.slerp(dir, 1.0 - exp(-3.0 * delta))
			if _t <= 0.0:
				var n := 9 if enraged else 7
				for i in n:
					var a := -SPRAY_ANGLE + 2.0 * SPRAY_ANGLE * float(i) / (n - 1)
					enemy.fire_bullet(_aim.rotated(a), 1.05)
				Sfx.play(&"splat", 0.0, 0.7)
				_s = S.RECOVER
				_t = 0.6
			return Vector2.ZERO
		S.RECOVER:
			if _t <= 0.0:
				_s = S.WALK
				_cd = randf_range(1.6, 2.4) * cd_mult() * (0.75 if enraged else 1.0)
			return dir * enemy.speed * 0.4
	return dir * enemy.speed


func _begin_lob(player: Player) -> void:
	_s = S.LOB_WINDUP
	_t = TELEGRAPH
	_targets.clear()
	var arena := Game.get_arena()
	var center := player.global_position if player else enemy.global_position
	var spread := 230.0 if enraged else 170.0
	_targets.append(center)
	for i in 4:
		var p := center + Vector2.from_angle(TAU * i / 4.0 + randf_range(-0.4, 0.4)) * randf_range(spread * 0.6, spread)
		_targets.append(arena.clamp_inside(p, 40.0) if arena else p)


func _land() -> void:
	for at in _targets:
		hit_player_in(at, BOMB_RADIUS, enemy.data.projectile_damage * 1.3)
		Fx.explosion(at, BOMB_RADIUS * 0.7)
		AcidPool.spawn(at, POOL)
	Events.screen_shake_requested.emit(0.4, 0.25)
	_targets.clear()
	summon_ring(&"runner", 3, enemy.radius + 60.0)   # etrafa 3 koşan zombi
	log_once("lob", "[Vlys] Asit bombaları düştü")
	_s = S.RECOVER
	_t = 0.5


func _threats(out: Array[Vector3]) -> void:
	match _s:
		S.LOB_WINDUP, S.LOB_FLIGHT:
			for at in _targets:
				out.append(Vector3(at.x, at.y, BOMB_RADIUS))
		S.SPRAY_WINDUP:
			lane_threats(out, enemy.global_position, _aim, 460.0, 260.0)


func draw(ci: CanvasItem) -> void:
	match _s:
		S.LOB_WINDUP, S.LOB_FLIGHT:
			var k := 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0) if _s == S.LOB_WINDUP else 1.0
			for at in _targets:
				BossBrain.draw_warning(ci, to_local(at), BOMB_RADIUS, k)
			if _s == S.LOB_FLIGHT:   # uçan bombalar (yay çizerek)
				var f := 1.0 - clampf(_t / FLIGHT, 0.0, 1.0)
				for at in _targets:
					var p := Vector2.ZERO.lerp(to_local(at), f) + Vector2(0, -sin(f * PI) * 220.0)
					ci.draw_circle(p, 13.0, Color("1c1418"))
					ci.draw_circle(p, 10.0, Color("8fe03a"))
					ci.draw_circle(p + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.7))
		S.SPRAY_WINDUP:
			var k := 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0)
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 13:
				pts.append(_aim.rotated(-SPRAY_ANGLE + 2.0 * SPRAY_ANGLE * i / 12.0) * 460.0)
			ci.draw_colored_polygon(pts, Color(BossBrain.WARN, 0.12 + 0.12 * k))
			pts.append(Vector2.ZERO)
			ci.draw_polyline(pts, Color(BossBrain.WARN, 0.8), 3.0, true)
