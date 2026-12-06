class_name CrusherBrain
extends BossBrain
## 10. dalga ara boss'u: EZİCİ
## - Hücum serisi: üç kez art arda, her biri kırmızı çizgiyle uyarılır
## - Yer sarsma: oyuncunun olduğu yere sıçrar (uyarı dairesi), inince şok halkası (mermi halkası)
## - %50 canın altında öfkelenir: daha hızlı, daha sık saldırır

enum S { CHASE, CHARGE_WINDUP, CHARGE, SLAM_WINDUP, SLAM_AIR, RECOVER }

var _s: S = S.CHASE
var _t: float = 0.0
var _cd: float = 2.5
var _charges_left: int = 0
var _charge_dir: Vector2 = Vector2.RIGHT
var _slam_from: Vector2
var _slam_to: Vector2
const SLAM_RADIUS := 150.0


func _mult() -> float:
	return 0.7 if enraged else 1.0


func tick(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enraged = true
		phase = 2
		enemy.visual.main_color = Color("8a2f2f")
		Fx.text(enemy.global_position + Vector2(0, -enemy.radius * 2.0), TranslationServer.translate("BOSS_ENRAGED"), Color("ff4f5e"), true)
		Events.screen_shake_requested.emit(0.4, 0.4)
		print("[Vlys] Boss öfkelendi: crusher")
	_t -= delta
	match _s:
		S.CHASE:
			_cd -= delta
			if _cd <= 0.0:
				if dist < 700.0 and randf() < 0.55:
					_charges_left = 3
					_begin_charge(dir)
				else:
					_s = S.SLAM_WINDUP
					_t = 0.55 * _mult()
					_slam_from = enemy.global_position
					_slam_to = player.global_position
			return dir * enemy.speed * (1.3 if enraged else 1.0)
		S.CHARGE_WINDUP:
			enemy.visual.flash = 0.5 + 0.5 * sin(_t * 40.0)
			_charge_dir = _charge_dir.slerp(dir, 1.0 - exp(-4.0 * delta))   # yönünü biraz takip eder
			enemy.queue_redraw()
			if _t <= 0.0:
				_s = S.CHARGE
				_t = 0.5
				enemy.visual.flash = 0.0
			return Vector2.ZERO
		S.CHARGE:
			enemy.queue_redraw()
			if _t <= 0.0:
				_charges_left -= 1
				if _charges_left > 0:
					_begin_charge(dir)
				else:
					_recover(0.8)
			return _charge_dir * enemy.speed * 5.0
		S.SLAM_WINDUP:
			_slam_to = _slam_to.lerp(player.global_position, 1.0 - exp(-2.0 * delta))
			enemy.visual.scale = Vector2(1.0 + (0.55 - _t) * 0.3, 1.0 - (0.55 - _t) * 0.3)
			enemy.queue_redraw()
			if _t <= 0.0:
				_s = S.SLAM_AIR
				_t = 0.75 * _mult()
				enemy.visual.scale = Vector2.ONE
			return Vector2.ZERO
		S.SLAM_AIR:
			# havada: hedefe doğru süzülür (havadayken dokunma hasarı yok)
			var total := 0.75 * _mult()
			var k := 1.0 - clampf(_t / total, 0.0, 1.0)
			enemy.global_position = _slam_from.lerp(_slam_to, k)
			enemy.visual.lift = sin(k * PI) * 120.0
			enemy.queue_redraw()
			if _t <= 0.0:
				enemy.visual.lift = 0.0
				_land()
			return Vector2.ZERO
		S.RECOVER:
			enemy.visual.flash = 0.0
			if _t <= 0.0:
				_s = S.CHASE
				_cd = randf_range(1.8, 2.6) * _mult()
			return dir * enemy.speed * 0.3
	return dir * enemy.speed


func is_airborne() -> bool:
	return _s == S.SLAM_AIR


func _begin_charge(dir: Vector2) -> void:
	_s = S.CHARGE_WINDUP
	_t = (0.6 if _charges_left == 3 else 0.4) * _mult()
	_charge_dir = dir


func _recover(t: float) -> void:
	_s = S.RECOVER
	_t = t


func _land() -> void:
	hit_player_in(enemy.global_position, SLAM_RADIUS, enemy.data.contact_damage * 1.6)
	Fx.explosion(enemy.global_position, SLAM_RADIUS)
	Events.screen_shake_requested.emit(0.6, 0.35)
	var n := 18 if enraged else 12
	var off := randf() * TAU
	for i in n:
		enemy.fire_bullet(Vector2.from_angle(off + TAU * float(i) / n), 0.9)
	_recover(0.9 * _mult())


func draw(ci: CanvasItem) -> void:
	match _s:
		S.CHARGE_WINDUP:
			ci.draw_line(Vector2.ZERO, _charge_dir * 480.0, Color(1, 0.2, 0.25, 0.35), enemy.radius * 1.4, true)
			ci.draw_line(Vector2.ZERO, _charge_dir * 480.0, Color(1, 0.3, 0.3, 0.8), 3.0, true)
		S.SLAM_WINDUP:
			BossBrain.draw_warning(ci, to_local(_slam_to), SLAM_RADIUS, 1.0 - clampf(_t / 0.55, 0.0, 1.0))
		S.SLAM_AIR:
			var total := 0.75 * _mult()
			BossBrain.draw_warning(ci, to_local(_slam_to), SLAM_RADIUS, 1.0 - clampf(_t / total, 0.0, 1.0))
