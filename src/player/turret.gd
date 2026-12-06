class_name Turret
extends Node2D
## Mühendisin kurduğu taret (TurretAbility): menzildeki en yakın zombiye ateş eder.
## Hasarı oyuncunun Menzilli Hasar ve Hasar% statlarıyla ölçeklenir. Dalga sonunda kaldırılır.

const PROJECTILE_SCENE := preload("res://src/weapons/projectile.tscn")
const RANGE := 430.0
const COOLDOWN := 0.85
const OUTLINE := Color("2b1d2e")

var player: Player
var base_damage: float = 6.0
var ranged_scaling: float = 0.8
var _cooldown: float = 0.5
var _aim: float = 0.0
var _spawn_t: float = 0.0
var _shot_data: WeaponData


func _ready() -> void:
	_shot_data = WeaponDB.get_weapon("pistol", 1)


func _physics_process(delta: float) -> void:
	if player == null or Game.current == null:
		return
	if _spawn_t < 1.0:
		_spawn_t = minf(_spawn_t + delta * 4.0, 1.0)
		scale = Vector2.ONE * (0.4 + 0.6 * _spawn_t)
	_cooldown -= delta
	var target := Combat.nearest_enemy(global_position, RANGE)
	if target == null:
		return
	var desired := (target.global_position - global_position).angle()
	_aim = lerp_angle(_aim, desired, 1.0 - exp(-15.0 * delta))
	queue_redraw()
	if _cooldown <= 0.0 and player.controls_enabled:
		_cooldown = COOLDOWN / maxf(1.0 + player.stats.attack_speed_pct / 100.0, 0.2)
		var dmg := maxf(1.0, (base_damage + player.stats.ranged_damage * ranged_scaling) * (1.0 + player.stats.damage_pct / 100.0))
		dmg *= 1.0 + 0.25 * RunState.item_tag_count("turret_damage")   # Takım Çantası
		var dir := Vector2.from_angle(_aim)
		var p := Pools.spawn(PROJECTILE_SCENE, Game.current.projectiles_root) as Projectile
		p.launch(global_position + Vector2(0, -12) + dir * 26.0, dir, _shot_data, dmg,
				0.05 + player.stats.get_capped(&"crit_chance") / 100.0, 0.0, RANGE)
		p.source = &"turret"


func _draw() -> void:
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	for x in [-14.0, 0.0, 14.0]:
		draw_line(Vector2(0, -2), Vector2(x, 15), OUTLINE, 7.0, true)
		draw_line(Vector2(0, -2), Vector2(x, 15), Color("7d8187"), 3.5, true)
	draw_circle(Vector2(0, -10), 15.0, OUTLINE)
	draw_circle(Vector2(0, -10), 12.5, Color("c98a2e"))
	draw_rect(Rect2(-9, -14, 18, 4), Color("2b2b2b"))   # uyarı şeridi
	var d := Vector2.from_angle(_aim)
	draw_line(Vector2(0, -12), Vector2(0, -12) + d * 26.0, OUTLINE, 10.0, true)
	draw_line(Vector2(0, -12), Vector2(0, -12) + d * 24.0, Color("5b6170"), 5.5, true)
	draw_circle(Vector2(0, -12), 6.0, Color("2f3440"))
	draw_circle(Vector2(-3, -15), 2.0, Color(1, 1, 1, 0.7))
