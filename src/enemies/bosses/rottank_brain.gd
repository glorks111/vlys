class_name RotTankBrain
extends BossBrain
## Sonsuz boss: ÇÜRÜMÜŞ TANK — zırhlı araç-zombi, yavaş
## - Zırh: aldığı hasar %45 azalır; top atışından sonra 1,6 sn namlusu soğurken zırhı açılır (%40 fazla hasar).
## - Top atışı: oyuncunun bulunduğu yere ve çevresine 1 sn uyarı daireleri, sonra patlamalar.
## - Ezme hücumu: kısa uyarı şeridi, sonra hızla ileri; yolundaki oyuncuyu ezer.
## - %50 altında öfkelenir: atışlar 5 mermi olur, hücum sonrası enkaz halkası saçar.

enum S { ROLL, SHELL_WINDUP, VENT, RAM_WINDUP, RAM }

const SHELL_RADIUS := 95.0
const RAM_SPEED := 4.2

var _s: S = S.ROLL
var _t: float = 0.0
var _cd: float = 2.5
var _shells: Array[Vector2] = []
var _dir: Vector2 = Vector2.RIGHT
var _lane: float = 500.0
var _hit: bool = false


func tick(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("rottank")
	_t -= delta
	match _s:
		S.ROLL:
			_cd -= delta
			if _cd <= 0.0 and player:
				if dist < 380.0 and randf() < 0.45:
					_s = S.RAM_WINDUP
					_t = TELEGRAPH * 0.8
					_dir = dir
					_lane = minf(distance_to_edge(enemy.global_position, _dir, enemy.radius), 700.0)
				else:
					_s = S.SHELL_WINDUP
					_t = TELEGRAPH
					_shells.clear()
					_shells.append(player.global_position)
					var arena := Game.get_arena()
					for i in (4 if enraged else 2):
						var p := player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(110.0, 220.0)
						_shells.append(arena.clamp_inside(p, 30.0) if arena else p)
			return dir * enemy.speed
		S.SHELL_WINDUP:
			if _t <= 0.0:
				for at in _shells:
					hit_player_in(at, SHELL_RADIUS, enemy.data.contact_damage * 1.3)
					Fx.explosion(at, SHELL_RADIUS * 0.8)
				Sfx.play(&"explosion", -2.0, 0.8)
				Events.screen_shake_requested.emit(0.45, 0.3)
				log_once("shell", "[Vlys] Çürümüş Tank top attı")
				_shells.clear()
				_s = S.VENT
				_t = 1.6
			return Vector2.ZERO
		S.VENT:
			if _t <= 0.0:
				_s = S.ROLL
				_cd = randf_range(2.0, 3.0) * cd_mult()
			return dir * enemy.speed * 0.25
		S.RAM_WINDUP:
			enemy.visual.flash = 0.4 + 0.4 * sin(_t * 36.0)
			if _t <= 0.0:
				enemy.visual.flash = 0.0
				_s = S.RAM
				_t = _lane / (enemy.speed * RAM_SPEED) + 0.05
				_hit = false
				Sfx.play(&"boss_roar", -6.0, 0.8)
			return Vector2.ZERO
		S.RAM:
			if not _hit and player and enemy.global_position.distance_to(player.global_position) < enemy.radius + player.hit_radius + 6.0:
				_hit = true
				player.damage_tag = "boss"
				player.take_damage_from(enemy.data.contact_damage * 1.5 * enemy.damage_multiplier(), enemy.global_position)
			if _t <= 0.0:
				if enraged:
					ring(12, 0.8)
				log_once("ram", "[Vlys] Çürümüş Tank ezme hücumu")
				_s = S.VENT
				_t = 1.0
				return Vector2.ZERO
			return _dir * enemy.speed * RAM_SPEED
	return dir * enemy.speed


func damage_taken_mult() -> float:
	return 1.4 if _s == S.VENT else 0.55


func _threats(out: Array[Vector3]) -> void:
	match _s:
		S.SHELL_WINDUP:
			for at in _shells:
				out.append(Vector3(at.x, at.y, SHELL_RADIUS))
		S.RAM_WINDUP, S.RAM:
			lane_threats(out, enemy.global_position, _dir, _lane, enemy.radius * 1.8)


func draw(ci: CanvasItem) -> void:
	var k := 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0)
	match _s:
		S.SHELL_WINDUP:
			for at in _shells:
				BossBrain.draw_warning(ci, to_local(at), SHELL_RADIUS, k)
		S.RAM_WINDUP:
			BossBrain.draw_lane(ci, Vector2.ZERO, _dir, _lane, enemy.radius * 1.8, k)
		S.VENT:
			# namludan çıkan duman: zırh açık
			var t := Time.get_ticks_msec() * 0.004
			for i in 3:
				ci.draw_circle(Vector2(enemy.radius * 0.9, -enemy.radius * 0.6 - i * 12.0 - fmod(t * 20.0, 12.0)), 7.0 + i * 2.0, Color(0.6, 0.6, 0.55, 0.35))
