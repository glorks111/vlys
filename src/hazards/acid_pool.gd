class_name AcidPool
extends Hazard
## Kademe 2: asit gölü. Üstünde duran oyuncuya 0,5 sn'de bir hasar verir, süre bitince söner.

const MAX_POOLS := 24
static var count: int = 0

var radius: float = 46.0
var damage: float = 2.0
var duration: float = 3.0
var _t: float = 0.0
var _tick: float = 0.0
var _seed: float = 0.0


static func spawn(at: Vector2, rules: Dictionary) -> void:
	if count >= MAX_POOLS or not rules.has("acid_pool"):
		return
	var cfg: Dictionary = rules["acid_pool"]
	var p := AcidPool.new()
	p.radius = cfg["radius"]
	p.damage = Hazard.wave_damage(cfg["damage"])
	p.duration = cfg["duration"]
	p._seed = randf() * TAU
	Hazard.add(p, at)
	DangerLog.once("acid", "[Vlys] Asit gölü oluştu")


func _enter_tree() -> void:
	count += 1


func _exit_tree() -> void:
	count -= 1


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		var player := Game.get_player()
		if player and not player.is_dead and global_position.distance_to(player.global_position) < radius + player.hit_radius * 0.5:
			_tick = 0.5
			player.damage_tag = "asit"
			player.take_damage(damage)
	queue_redraw()


func _draw() -> void:
	var grow := clampf(_t / 0.25, 0.0, 1.0)
	var fade := clampf((duration - _t) / 0.6, 0.0, 1.0)
	var r := radius * grow
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		var wob := 1.0 + 0.12 * sin(a * 3.0 + _seed) + 0.06 * sin(a * 5.0 + _seed * 2.0 + _t * 3.0)
		pts.append(Vector2.from_angle(a) * r * wob * Vector2(1.0, 0.7))
	if r > 2.0:
		draw_colored_polygon(pts, Color(0.45, 0.85, 0.15, 0.42 * fade))
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(p * 0.62)
		draw_colored_polygon(inner, Color(0.65, 1.0, 0.25, 0.35 * fade))
		for i in 3:
			var a2 := _seed + float(i) * 2.1 + _t * 1.5
			var bp := Vector2(cos(a2), sin(a2) * 0.7) * r * 0.45
			draw_circle(bp, 3.0 + 2.0 * absf(sin(_t * 4.0 + i)), Color(0.85, 1.0, 0.5, 0.55 * fade))
