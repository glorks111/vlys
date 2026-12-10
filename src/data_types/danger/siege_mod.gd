class_name SiegeMod
extends DangerModifier
## Kademe 7: her dalganın ortasında iki ayrı yönden kuşatma sürüsü gelir; boss'lar daha hızlı.

@export var at_ratios: PackedFloat32Array = PackedFloat32Array([0.55, 0.3])   ## kalan süre oranı
@export var base_count: int = 6
@export var per_wave: float = 0.45
@export var max_count: int = 16
@export var boss_speed_multiplier: float = 1.15


func wave_start(wm: WaveManager, wave: int) -> void:
	var n := mini(base_count + roundi(wave * per_wave), max_count)
	for r in at_ratios:
		for side in 2:   # aynı anda iki ayrı noktadan (her grup kendi rastgele kenar noktasını seçer)
			var data := wm.spawn_table.pick(wave, RunState.rng, RunState.danger_rules())
			if data and data.behavior != EnemyData.Behavior.BOSS:
				wm.schedule_group(data, n, r, "Kuşatma")


func enemy_spawned(enemy: Enemy) -> void:
	if enemy.is_boss():
		enemy.speed *= boss_speed_multiplier
