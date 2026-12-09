class_name CharacterData
extends Resource
## Oynanabilir karakter. data/characters/<id>.tres

enum Accessory { NONE, HEADBAND, BEARD, GLASSES, GOGGLES, HELMET, APRON, CAP, POLICE_CAP, GAS_MASK, HOOD, STRAW_HAT, SKATE_HELMET, MINER_HELMET, TRAPPER_HAT }
## WIN_DANGER: en az unlock_value tehlikesinde 20. dalgayı geç · CHARS_WON: unlock_value farklı karakterle 20. dalgayı geç
enum Unlock { NONE, BEST_WAVE, TOTAL_KILLS, WINS, WIN_DANGER, CHARS_WON }

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
@export var color: Color = Color("ffcf4a")
@export var portrait: Texture2D

@export_group("Kurallar")
@export var stat_modifiers: StatBlock      ## başlangıç statlarına eklenir (Şans +30 vb.)
@export var max_hp_multiplier: float = 1.0 ## Şanslı: 0.75
@export var range_multiplier: float = 1.0  ## Barbar: 0.5
@export var melee_damage_multiplier: float = 1.0  ## Barbar: 1.3
@export var ranged_damage_multiplier: float = 1.0 ## Asker: 1.25
@export var can_use_melee: bool = true
@export var can_use_ranged: bool = true
@export_range(1, 6) var max_weapon_slots: int = 6
@export var ranged_attack_speed_bonus: float = 0.0  ## Eski Asker: ateşli silahlarda +% saldırı hızı
@export var ranged_crit_bonus: float = 0.0          ## Eski Asker: ateşli silahlarda +% kritik
@export var crit_chance_multiplier: float = 1.0     ## Doktor: 0.5
@export var heal_multiplier: float = 1.0            ## Doktor: 1.5 (tüm iyileşmeler)
@export var material_gain_pct: float = 0.0          ## Kurye: +10
## Yakın dövüş vuruşlarına eklenen efektler (Kasap: kanama)
@export var melee_hit_effects: Array[HitEffect] = []
## Özel yetenekler (taret, barikat, kanamadan iyileşme, kalkan...)
@export var abilities: Array[CharacterAbility] = []
## Tüm silah vuruşlarına eklenen efektler (Kimyager: zehir)
@export var all_hit_effects: Array[HitEffect] = []
@export var no_regen: bool = false            ## Tarikatçı: can yenilenmesi yok
@export_range(0.0, 0.9) var front_guard: float = 0.0   ## Polis: önden gelen hasar azaltma oranı
@export var dash_cooldown_multiplier: float = 1.0     ## Kaykaycı: 0.5
@export var explosion_radius_multiplier: float = 1.0  ## Madenci: patlama ve ezme yarıçapı

@export_group("Başlangıç")
## Run başında seçilebilecek silah aileleri (tier I)
## Öfke yeteneği (ULTİ): src/data_types/ultimates
@export var ultimate: UltimateAbility
@export var starting_weapon_options: PackedStringArray = PackedStringArray(["pistol"])

@export_group("Görünüm")
@export var hair_color: Color = Color("ffd84a")
@export var jacket_color: Color = Color("7a4a26")
@export var shirt_color: Color = Color("e3cf98")
@export var pants_color: Color = Color("a08c5e")
@export var skin_color: Color = Color("ffd9b0")
@export var accessory: Accessory = Accessory.NONE
@export var accessory_color: Color = Color("e04848")

@export_group("Kilit")
@export var unlocked_by_default: bool = false
@export var unlock_type: Unlock = Unlock.NONE
@export var unlock_value: int = 0
@export var gem_cost: int = 0
@export var is_premium: bool = false       ## karakter paketinde (IAP)


## Meta istatistiklere göre açık mı?
func is_unlocked(meta: Dictionary) -> bool:
	if unlocked_by_default:
		return true
	if String(id) in meta.get("unlocked_characters", []):
		return true
	var stats: Dictionary = meta.get("stats", {})
	match unlock_type:
		Unlock.BEST_WAVE: return int(stats.get("best_wave", 0)) >= unlock_value
		Unlock.TOTAL_KILLS: return int(stats.get("kills", 0)) >= unlock_value
		Unlock.WINS: return int(stats.get("wins", 0)) >= unlock_value
		Unlock.WIN_DANGER:
			var best := -1
			for v in (meta.get("character_best_danger", {}) as Dictionary).values():
				best = maxi(best, int(v))
			return best >= unlock_value
		Unlock.CHARS_WON:
			return (meta.get("character_best_danger", {}) as Dictionary).size() >= unlock_value
	return false


## Kilit ilerlemesi: [şu an, hedef] (ilerleme çubuğu için)
func unlock_progress(meta: Dictionary) -> Vector2i:
	var stats: Dictionary = meta.get("stats", {})
	match unlock_type:
		Unlock.BEST_WAVE: return Vector2i(int(stats.get("best_wave", 0)), unlock_value)
		Unlock.TOTAL_KILLS: return Vector2i(int(stats.get("kills", 0)), unlock_value)
		Unlock.WINS: return Vector2i(int(stats.get("wins", 0)), unlock_value)
		Unlock.CHARS_WON: return Vector2i((meta.get("character_best_danger", {}) as Dictionary).size(), unlock_value)
		Unlock.WIN_DANGER:
			var best := -1
			for v in (meta.get("character_best_danger", {}) as Dictionary).values():
				best = maxi(best, int(v))
			return Vector2i(maxi(best, 0), unlock_value)
	return Vector2i(0, 0)
