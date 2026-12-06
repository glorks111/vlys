class_name BossBrain
extends RefCounted
## Boss yapay zekâsının tabanı. Enemy (behavior = BOSS) her fizik karesinde tick() çağırır,
## _draw içinde draw() ile uyarı çizimleri yapılır (düşmanın yerel koordinatlarında).
## Yeni boss = bu sınıftan türet + EnemyData.boss_kind + BossBrain.create'e ekle.

var enemy: Enemy
var phase: int = 1
var enraged: bool = false


static func create(kind: StringName, e: Enemy) -> BossBrain:
	var b: BossBrain
	match kind:
		&"crusher": b = CrusherBrain.new()
		&"patient_zero": b = PatientZeroBrain.new()
		_: b = CrusherBrain.new()
	b.enemy = e
	b.start()
	return b


func start() -> void:
	pass


## Hareket vektörünü döndürür
func tick(_delta: float, dir: Vector2, _dist: float, _player: Player) -> Vector2:
	return dir * enemy.speed


func draw(_ci: CanvasItem) -> void:
	pass


## Havadayken dokunma hasarı vermez (Ezici'nin sıçraması)
func is_airborne() -> bool:
	return false


func hp_ratio() -> float:
	return enemy.hp / maxf(enemy.max_hp, 1.0)


func to_local(world: Vector2) -> Vector2:
	return world - enemy.global_position


func log_once(key: String, msg: String) -> void:
	DangerLog.once(key + str(enemy.get_instance_id()), msg)


## Uyarılı daire (telegraph) çizimi: k = 0..1 dolma oranı
static func draw_warning(ci: CanvasItem, at: Vector2, r: float, k: float, col: Color = Color(1.0, 0.25, 0.2)) -> void:
	ci.draw_circle(at, r, Color(col, 0.10 + 0.08 * k))
	ci.draw_arc(at, r, 0.0, TAU, 48, Color(col, 0.75), 3.0, true)
	ci.draw_circle(at, r * k, Color(col, 0.22))


## Daire içindeki oyuncuya hasar
func hit_player_in(at: Vector2, r: float, damage: float) -> void:
	var p := Game.get_player()
	if p and not p.is_dead and p.global_position.distance_to(at) < r + p.hit_radius:
		p.damage_tag = "boss"
		p.take_damage(damage * enemy.damage_multiplier())
