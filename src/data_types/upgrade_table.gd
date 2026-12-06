class_name UpgradeTable
extends Resource
## Level-up seçenekleri ve nadirlik ihtimalleri. data/upgrades/upgrade_table.tres
## Nadirlik ihtimali dalga ilerledikçe artar ve Şans statıyla çarpılır.

@export var upgrades: Array[UpgradeData] = []

@export_group("Nadirlik (dalga başına artış, üst sınır)")
@export var rare_base: float = 0.10
@export var rare_per_wave: float = 0.03
@export var rare_max: float = 0.45
@export var epic_per_wave: float = 0.012
@export var epic_max: float = 0.25
@export var legendary_start_wave: int = 5
@export var legendary_per_wave: float = 0.005
@export var legendary_max: float = 0.08

@export_group("Yenileme")
@export var reroll_base_cost: int = 3
@export var reroll_cost_per_wave: float = 0.8


func roll_rarity(wave: int, luck: float, rng: RandomNumberGenerator) -> int:
	var luck_mult := maxf(1.0 + luck / 100.0, 0.1)
	var w := float(wave - 1)
	var legendary := clampf((wave - legendary_start_wave) * legendary_per_wave, 0.0, legendary_max) * luck_mult
	var epic := clampf(w * epic_per_wave, 0.0, epic_max) * luck_mult
	var rare := clampf(rare_base + w * rare_per_wave, 0.0, rare_max) * luck_mult
	var r := rng.randf()
	if r < legendary:
		return GameConst.Rarity.LEGENDARY
	if r < legendary + epic:
		return GameConst.Rarity.EPIC
	if r < legendary + epic + rare:
		return GameConst.Rarity.RARE
	return GameConst.Rarity.COMMON


## Birbirinden farklı statlarda `count` seçenek: [{stat, rarity, amount}]
func roll_options(count: int, wave: int, luck: float, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var pool := upgrades.duplicate()
	var out: Array[Dictionary] = []
	while out.size() < count and not pool.is_empty():
		var total := 0.0
		for u: UpgradeData in pool:
			total += u.weight
		var r := rng.randf() * total
		var chosen: UpgradeData = pool[pool.size() - 1]
		for u: UpgradeData in pool:
			r -= u.weight
			if r <= 0.0:
				chosen = u
				break
		pool.erase(chosen)
		var rarity := roll_rarity(wave, luck, rng)
		out.append({"stat": chosen.stat, "rarity": rarity, "amount": chosen.amount_for(rarity)})
	return out


func reroll_cost(wave: int, reroll_count: int) -> int:
	# her yenileme bir öncekinden belirgin pahalı (1×, 4×, 9×, 16×...); sayaç dalga boyunca sıfırlanmaz
	return int(ceil((reroll_base_cost + wave * reroll_cost_per_wave) * pow(1.0 + reroll_count, 2.0)))
