class_name ShadeBrain
extends BossBrain
## Sonsuz boss: GÖLGE İKİZLER — hep ikili gelir (BossBalance), hızlı ve kırılgan
## - Işınlanma: oyuncunun yanında 0,8 sn mor uyarı dairesi belirir, ikiz oraya ışınlanıp pençe savurur.
## - Gölge oku: oyuncuya doğru 5'li yelpaze mermi.
## - İkizinden biri ölünce diğeri öfkelenir (daha hızlı ışınlanır, yelpaze genişler).

enum S { CHASE, BLINK_WINDUP, VOLLEY_WINDUP, RECOVER }

const BLINK_WARN := 0.8
const SLASH_RADIUS := 115.0
const PURPLE := Color(0.8, 0.35, 1.0)

static var alive: Array[ShadeBrain] = []

var _s: S = S.CHASE
var _t: float = 0.0
var _cd: float = 2.0
var _to: Vector2
var _removed: bool = false


func start() -> void:
	alive.append(self)
	_cd = randf_range(1.5, 3.0)


func on_removed() -> void:
	super.on_removed()
	if _removed:
		return
	_removed = true
	alive.erase(self)
	for b in alive:
		if is_instance_valid(b.enemy) and b.enemy.is_alive and not b.enraged:
			b.enrage("shade")


func tick(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	_t -= delta
	match _s:
		S.CHASE:
			_cd -= delta
			if _cd <= 0.0 and player:
				if dist > 260.0 or randf() < 0.55:
					_s = S.BLINK_WINDUP
					_t = BLINK_WARN
					var arena := Game.get_arena()
					_to = player.global_position + Vector2.from_angle(randf() * TAU) * 70.0
					if arena:
						_to = arena.clamp_inside(_to, enemy.radius)
				else:
					_s = S.VOLLEY_WINDUP
					_t = 0.6
			return dir * enemy.speed
		S.BLINK_WINDUP:
			if _t <= 0.0:
				RingFx.spawn(enemy.global_position, enemy.radius * 1.6, PURPLE)
				enemy.global_position = _to
				hit_player_in(_to, SLASH_RADIUS, enemy.data.contact_damage * 1.2)
				RingFx.spawn(_to, SLASH_RADIUS, PURPLE)
				Sfx.play(&"swing", 0.0, 0.7)
				log_once("blink", "[Vlys] Gölge İkiz ışınlandı")
				_s = S.RECOVER
				_t = 0.7
			return Vector2.ZERO
		S.VOLLEY_WINDUP:
			enemy.visual.flash = 0.3 + 0.3 * sin(_t * 30.0)
			if _t <= 0.0:
				enemy.visual.flash = 0.0
				var n := 7 if enraged else 5
				for i in n:
					enemy.fire_bullet(dir.rotated((float(i) - (n - 1) * 0.5) * 0.2), 1.1)
				log_once("volley", "[Vlys] Gölge İkiz ok yağdırdı")
				_s = S.RECOVER
				_t = 0.5
			return Vector2.ZERO
		S.RECOVER:
			if _t <= 0.0:
				_s = S.CHASE
				_cd = randf_range(2.2, 3.4) * cd_mult() * (0.6 if enraged else 1.0)
			return dir * enemy.speed * 0.4
	return dir * enemy.speed


func _threats(out: Array[Vector3]) -> void:
	if _s == S.BLINK_WINDUP:
		out.append(Vector3(_to.x, _to.y, SLASH_RADIUS))


func draw(ci: CanvasItem) -> void:
	if _s == S.BLINK_WINDUP:
		BossBrain.draw_warning(ci, to_local(_to), SLASH_RADIUS, 1.0 - clampf(_t / BLINK_WARN, 0.0, 1.0), PURPLE)
