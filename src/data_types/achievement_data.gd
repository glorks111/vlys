class_name AchievementData
extends Resource
## Bir başarım: "stat" sayacı "target"a ulaşınca açılır ve ödülleri kalıcı olarak açar.
## Sayaçları AchievementTracker (oyun sırasında) Achievements.report(stat, değer) ile bildirir.
## Kilitli silah/eşya/karakterler, bir başarımın ödülü oldukları için kilitlidir.

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
@export var stat: StringName = &""
@export var target: int = 1
@export var show_progress: bool = true          ## "320 / 500" ilerlemesi gösterilsin mi
@export var color: Color = Color("ffcf4a")

@export_group("Ödüller")
@export var reward_weapons: PackedStringArray = []
@export var reward_items: PackedStringArray = []
@export var reward_characters: PackedStringArray = []
