class_name WeaponData
extends Resource
## Bir silahın tek bir tier'ının verisi. data/weapons/<aile>_<tier>.tres olarak saklanır.
## Örn: pistol_1.tres, pistol_2.tres ... next_tier ile birbirine bağlanır.

enum Kind { MELEE, RANGED }
enum Style {
	STAB,       ## Bıçak: ileri hızlı dürtme
	SWING,      ## Kılıç: yay şeklinde savurma
	SMASH,      ## Balyoz: yavaş, geri itmeli darbe
	THRUST,     ## Mızrak: uzun düz delici dürtme
	SHOT,       ## Tabanca: tek mermi
	SPREAD,     ## Pompalı: yelpaze
	AUTO,       ## SMG: hızlı, sapmalı
	PIERCE,     ## Keskin nişancı: delip geçen mermi
	EXPLOSIVE,  ## Roketatar: alan hasarı
	BEAM,       ## (kullanılmıyor; .tres sıra numaraları kaymasın diye duruyor)
	FLAME,      ## Alev makinesi: kısa menzilli, sönen alev parçacıkları
	HOMING,     ## (kullanılmıyor)
}

@export_group("Kimlik")
@export var id: StringName = &""           ## benzersiz: "pistol_1"
@export var family: StringName = &""       ## birleştirme anahtarı: "pistol"
@export var name_key: String = ""          ## çeviri anahtarı: "WEAPON_PISTOL"
@export var icon: Texture2D
@export_range(1, 4) var tier: int = 1
@export var kind: Kind = Kind.RANGED
@export var style: Style = Style.SHOT

@export_group("Hasar")
@export var base_damage: float = 10.0
## Yakın Hasar (melee) veya Menzilli Hasar (ranged) stat'ının hasara eklenen oranı. 1.0 = %100
@export var stat_scaling: float = 1.0
@export var cooldown: float = 1.0          ## saniye (Saldırı Hızı % ile kısalır)
@export var attack_range: float = 350.0    ## piksel (Menzil stat'ı eklenir)
@export_range(0.0, 1.0) var crit_chance: float = 0.05
@export var crit_multiplier: float = 2.0
@export var knockback: float = 0.0

@export_group("Mermi / Vuruş")
@export var projectile_count: int = 1
@export var spread_degrees: float = 0.0    ## SPREAD için toplam yelpaze açısı
@export var inaccuracy_degrees: float = 0.0 ## AUTO için rastgele sapma
@export var projectile_speed: float = 1400.0
@export var pierce: int = 0                ## kaç düşmanı delip geçer
@export var aoe_radius: float = 0.0        ## EXPLOSIVE için patlama yarıçapı
@export var swing_arc_degrees: float = 100.0 ## SWING için yay açısı
## Vuruş efektleri (kanama, yanma, yavaşlatma). Alan hasarında patlamadaki herkese uygulanır.
@export var effects: Array[HitEffect] = []

@export_group("Mağaza")
@export var price: int = 20
@export var next_tier: WeaponData
@export var unlocked_by_default: bool = true

@export_group("Görsel")
@export var color: Color = Color.WHITE
@export var custom_scene: PackedScene      ## boşsa genel silah sahnesi kullanılır


## Evrimleşmiş silah (Evolution.data_for üretir; .tres'i yok)
var evolved: bool = false


func get_tier_color() -> Color:
	if evolved:
		return Evolution.EVO_COLOR
	return GameConst.TIER_COLORS[clampi(tier - 1, 0, 3)]


func is_melee() -> bool:
	return kind == Kind.MELEE


func can_merge_with(other: WeaponData) -> bool:
	return other != null and other.family == family and other.tier == tier and next_tier != null
