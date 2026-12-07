class_name WeeklyMod
extends DangerModifier
## Haftalık meydan okumanın kod içi mekanikleri (Weekly.activate ekler; .tres'i yok).

var fast: bool = false        ## zombiler %25 hızlı
var explosive: bool = false   ## ölen zombi %8 ihtimalle patlar
var acid: bool = false        ## ölen zombi %12 ihtimalle asit gölü bırakır

const ACID_RULES := {"acid_pool": {"duration": 3.0, "damage": 2.0, "radius": 46.0}}


func enemy_spawned(enemy: Enemy) -> void:
	if fast and not enemy.is_boss():
		enemy.speed *= 1.25


func enemy_died(enemy: Enemy, pos: Vector2) -> void:
	if enemy.is_boss():
		return
	if explosive and not enemy.is_elite() and RunState.rng.randf() < 0.08:
		DeathBomb.spawn(pos, 70.0, 3.0, 0.6)
	if acid and RunState.rng.randf() < 0.12:
		AcidPool.spawn(pos, ACID_RULES)
