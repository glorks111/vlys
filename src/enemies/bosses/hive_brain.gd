class_name HiveBrain
extends BossBrain
## Sonsuz boss: KOVAN TİTANI — çok yavaş, dev gövde
## - Her 7 sn'de bir: 1 sn uyarı halkalarından sonra çevresine zombi döker (sayı öfkeyle artar).
## - Kovan patlaması: 1 sn çevresinde uyarı dairesi, sonra asit mermisi halkası + yakına asit gölleri.
## - Canının her %25'ini kaybettiğinde gövdesi yarılır: anında köpek sürüsü saçar.
## - %50 altında öfkelenir: daha sık döker, patlamaları çift halka olur.

enum S { WALK, BURST_WINDUP, RECOVER }

const SPILL_EVERY := 7.0
const BURST_RADIUS := 170.0

var _s: S = S.WALK
var _t: float = 0.0
var _cd: float = 3.5
var _spill_t: float = 2.5
var _next_split: float = 0.75


func tick(delta: float, dir: Vector2, dist: float, _player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("hive")
	if hp_ratio() < _next_split:
		_next_split -= 0.25
		summon_ring(&"dog", 5 if enraged else 4, enemy.radius + 60.0)
		Events.screen_shake_requested.emit(0.4, 0.3)
		Sfx.play(&"splat", 0.0, 0.6)
		log_once("split", "[Vlys] Kovan Titanı yarıldı, köpekler saçıldı")
	_spill_t -= delta
	if _spill_t <= 0.0:
		_spill_t = SPILL_EVERY * cd_mult() * (0.7 if enraged else 1.0)
		summon_ring(&"runner", 7 if enraged else 5, enemy.radius + 110.0)
		Sfx.play(&"scream", -4.0, 0.5)
		log_once("spill", "[Vlys] Kovan Titanı zombi döktü")
	_t -= delta
	match _s:
		S.WALK:
			_cd -= delta
			if _cd <= 0.0 and dist < BURST_RADIUS + 260.0:
				_s = S.BURST_WINDUP
				_t = TELEGRAPH
			return dir * enemy.speed
		S.BURST_WINDUP:
			enemy.visual.scale = Vector2.ONE * (1.0 + (TELEGRAPH - _t) * 0.1)
			if _t <= 0.0:
				enemy.visual.scale = Vector2.ONE
				hit_player_in(enemy.global_position, BURST_RADIUS, enemy.data.contact_damage * 1.2)
				ring(16, 0.8)
				if enraged:
					ring(16, 0.55, randf() * TAU)
				for i in 3:
					var at := enemy.global_position + Vector2.from_angle(randf() * TAU) * randf_range(80.0, BURST_RADIUS)
					AcidPool.spawn(at, {"acid_pool": {"duration": 4.0, "damage": 2.0, "radius": 55.0}})
				RingFx.spawn(enemy.global_position, BURST_RADIUS, Color("c8a040"))
				Fx.explosion(enemy.global_position, BURST_RADIUS * 0.6)
				Events.screen_shake_requested.emit(0.4, 0.3)
				log_once("burst", "[Vlys] Kovan Titanı patladı")
				_s = S.RECOVER
				_t = 0.8
			return Vector2.ZERO
		S.RECOVER:
			if _t <= 0.0:
				_s = S.WALK
				_cd = randf_range(3.0, 4.2) * cd_mult()
			return dir * enemy.speed * 0.3
	return dir * enemy.speed


func _threats(out: Array[Vector3]) -> void:
	if _s == S.BURST_WINDUP:
		out.append(Vector3(enemy.global_position.x, enemy.global_position.y, BURST_RADIUS))


func draw(ci: CanvasItem) -> void:
	if _s == S.BURST_WINDUP:
		BossBrain.draw_warning(ci, Vector2.ZERO, BURST_RADIUS, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
