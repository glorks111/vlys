class_name ShopConfig
extends Resource
## Mağaza ayarları: data/shop/shop_config.tres

@export var slot_count: int = 4
@export_range(0.0, 1.0) var weapon_chance: float = 0.45   ## her slotun silah olma ihtimali
@export var min_weapon_offers: int = 1                    ## en az bu kadar silah teklifi
@export_group("Fiyat")
@export var price_growth_per_wave: float = 0.08           ## fiyat × (1 + (dalga-1) × bu)
@export_range(0.0, 1.0) var sell_ratio: float = 0.4       ## silah satış oranı
@export_group("Yenileme")
@export var reroll_base: int = 2
@export var reroll_base_per_wave: float = 0.75
@export var reroll_step: int = 2
@export var reroll_step_per_wave: float = 0.5
@export_group("Nadirlik / tier (dalga başına, Şans ile çarpılır)")
@export var rare_per_wave: float = 0.035
@export var rare_max: float = 0.5
@export var epic_start_wave: int = 4
@export var epic_per_wave: float = 0.015
@export var epic_max: float = 0.28
@export var legendary_start_wave: int = 10
@export var legendary_per_wave: float = 0.006
@export var legendary_max: float = 0.1


func price_multiplier(wave: int) -> float:
	return 1.0 + float(wave - 1) * price_growth_per_wave


func reroll_cost(wave: int, count: int) -> int:
	var base := reroll_base + int(wave * reroll_base_per_wave)
	var step := reroll_step + int(wave * reroll_step_per_wave)
	# Aynı mağazada art arda yenileme pahalılaşır (sürekli yenileyip istediğini almak zor olsun)
	return base + step * count + int(step * count * count / 2)


## 0 sıradan / I, 1 nadir / II, 2 epik / III, 3 efsanevi / IV
func roll_rarity(wave: int, luck: float, rng: RandomNumberGenerator) -> int:
	var lm := maxf(1.0 + luck / 100.0, 0.1)
	var leg := clampf((wave - legendary_start_wave) * legendary_per_wave, 0.0, legendary_max) * lm
	var epic := clampf((wave - epic_start_wave) * epic_per_wave, 0.0, epic_max) * lm
	var rare := clampf(wave * rare_per_wave, 0.0, rare_max) * lm
	var r := rng.randf()
	if r < leg:
		return 3
	if r < leg + epic:
		return 2
	if r < leg + epic + rare:
		return 1
	return 0
