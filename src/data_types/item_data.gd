class_name ItemData
extends Resource
## Mağazada satılan pasif eşya. Artı ve eksi birlikte içerebilir:
## stats.damage_pct = 20, stats.move_speed_pct = -10

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""          ## boşsa açıklama statlardan otomatik üretilir
@export var icon: Texture2D
@export var rarity: GameConst.Rarity = GameConst.Rarity.COMMON
@export var price: int = 15
@export var stats: StatBlock
@export var max_count: int = 0             ## 0 = sınırsız
@export var tags: PackedStringArray = []   ## özel efekt anahtarları (ileride)
@export var unlocked_by_default: bool = true
@export var color: Color = Color("9bd16b")
