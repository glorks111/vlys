class_name BarricadeAbility
extends CharacterAbility
## Mühendis: belirli aralıklarla oyuncunun önüne zombileri durduran barikat kurar.

@export var interval: float = 20.0
@export var hp: float = 60.0
@export var duration: float = 8.0


func on_wave_start(player: Player) -> void:
	state(player)["t"] = interval * 0.5


func tick(player: Player, delta: float) -> void:
	var s := state(player)
	s["t"] = float(s.get("t", 0.0)) + delta
	if s["t"] < interval:
		return
	s["t"] = 0.0
	var dir := player.velocity.normalized()
	if dir == Vector2.ZERO:
		var near := Combat.nearest_enemy(player.global_position, 600.0)
		dir = (near.global_position - player.global_position).normalized() if near else Vector2.RIGHT
	var b := Barricade.new()
	b.max_hp = hp * (1.0 + player.stats.armor * 0.05)
	b.lifetime = duration
	player.get_parent().add_child(b)
	b.global_position = Game.get_arena().clamp_inside(player.global_position + dir * 110.0, 50.0)
	b.rotation = dir.angle() + PI / 2.0
	b.reset_physics_interpolation()
	print("[Vlys] Barikat kuruldu")


func on_wave_end(_player: Player) -> void:
	Barricade.clear_all()
