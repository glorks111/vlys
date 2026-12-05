class_name SpawnTable
extends Resource
## Hangi düşmanın hangi dalgadan itibaren, hangi ağırlıkla çıkacağı.
## data/enemies/spawn_table.tres — yeni düşman türü eklemek için listeye ekleyin.
## (Can/hasar/yoğunluk formülleri wave_config.tres'te kalır.)

@export var enemies: Array[EnemyData] = []
@export var elite: EnemyData
## Elit kesin çıkan dalgalar
@export var elite_waves: PackedInt32Array = PackedInt32Array([7, 14, 18])
## Bu dalgadan itibaren zorluğa bağlı ek elit ihtimali (DifficultyData.elite_wave_chance)
@export var elite_min_wave: int = 5
## Yeni çıkan tür, ilk dalgalarında bu kadar dalga boyunca kademeli artar
@export var phase_in_waves: int = 3


func pick(wave: int, rng: RandomNumberGenerator) -> EnemyData:
	var total := 0.0
	var weights: Array[float] = []
	for e in enemies:
		var w := _weight(e, wave)
		weights.append(w)
		total += w
	if total <= 0.0:
		return enemies[0] if not enemies.is_empty() else null
	var r := rng.randf() * total
	for i in enemies.size():
		r -= weights[i]
		if r <= 0.0:
			return enemies[i]
	return enemies[enemies.size() - 1]


func is_elite_wave(wave: int, difficulty: DifficultyData, rng: RandomNumberGenerator) -> bool:
	if elite == null:
		return false
	if wave in elite_waves:
		return true
	return wave >= elite_min_wave and rng.randf() < difficulty.elite_wave_chance


func _weight(e: EnemyData, wave: int) -> float:
	if wave < e.first_wave or (e.last_wave > 0 and wave > e.last_wave):
		return 0.0
	var ramp := clampf(float(wave - e.first_wave + 1) / float(maxi(phase_in_waves, 1)), 0.0, 1.0)
	return e.spawn_weight * ramp
