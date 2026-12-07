class_name MotherBrain
extends BossBrain
## 16. dalga boss'u: NEKRO-PARAZİT (Horde Mother) — orta hız
## - Kemik kalkan: etrafında dönen 6 kemik oyuncu mermilerini engeller. Her kemik 6 isabette kırılır,
##   7 sn sonra yeniden çıkar. (Yakın dövüş ve patlamalar kalkandan etkilenmez.)
## - Her 6 sn'de bir: etrafında 1 sn uyarı daireleri, sonra patlayan şişman zombiler doğar.
## - Kemik dikeni: 1 sn çevresinde uyarı halkası, sonra her yöne kemik parçası (mermi halkası).
## - %50 altında öfkelenir: kemikler daha hızlı yenilenir, çağırma sayısı artar.

enum S { WALK, SPIKE_WINDUP, RECOVER }

const SUMMON_EVERY := 6.0
const SPIKE_RADIUS := 150.0

var _s: S = S.WALK
var _t: float = 0.0
var _cd: float = 3.0
var _summon_t: float = 2.0


func start() -> void:
	add_bones(6, enemy.radius + 40.0)


func tick(delta: float, dir: Vector2, dist: float, _player: Player) -> Vector2:
	if not enraged and hp_ratio() < 0.5:
		enrage("mother")
		_bone_regrow_time = 4.5
	_summon_t -= delta
	if _summon_t <= 0.0:
		_summon_t = SUMMON_EVERY * cd_mult()
		summon_ring(&"fatty", 4 if enraged else 3, enemy.radius + 120.0)
		Sfx.play(&"scream", -4.0, 0.6)
	_t -= delta
	match _s:
		S.WALK:
			_cd -= delta
			if _cd <= 0.0:
				_s = S.SPIKE_WINDUP
				_t = TELEGRAPH
			# mesafesini korur: sürüsünün arkasında durmayı sever
			if dist < 260.0:
				return -dir * enemy.speed * 0.6
			return dir * enemy.speed
		S.SPIKE_WINDUP:
			enemy.visual.flash = 0.3 + 0.3 * sin(_t * 30.0)
			if _t <= 0.0:
				enemy.visual.flash = 0.0
				hit_player_in(enemy.global_position, SPIKE_RADIUS, enemy.data.contact_damage * 1.3)
				ring(20 if enraged else 14, 0.9)
				RingFx.spawn(enemy.global_position, SPIKE_RADIUS, Color("e8e0c8"))
				Events.screen_shake_requested.emit(0.35, 0.25)
				_s = S.RECOVER
				_t = 0.6
			return Vector2.ZERO
		S.RECOVER:
			if _t <= 0.0:
				_s = S.WALK
				_cd = randf_range(2.6, 3.6) * cd_mult()
			return dir * enemy.speed * 0.3
	return dir * enemy.speed


func _threats(out: Array[Vector3]) -> void:
	if _s == S.SPIKE_WINDUP:
		out.append(Vector3(enemy.global_position.x, enemy.global_position.y, SPIKE_RADIUS))


func draw(ci: CanvasItem) -> void:
	if _s == S.SPIKE_WINDUP:
		BossBrain.draw_warning(ci, Vector2.ZERO, SPIKE_RADIUS, 1.0 - clampf(_t / TELEGRAPH, 0.0, 1.0))
	# mor nabız (sürü anası)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	ci.draw_arc(Vector2.ZERO, enemy.radius + 40.0, 0.0, TAU, 48, Color(0.75, 0.4, 1.0, 0.12 + 0.12 * pulse), 2.0, true)
