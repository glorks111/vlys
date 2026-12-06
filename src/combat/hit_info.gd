class_name HitInfo
extends RefCounted
## Tek bir vuruşun bilgisi.

var amount: int = 1
var is_crit: bool = false
var knockback: float = 0.0
var direction: Vector2 = Vector2.ZERO
var life_steal_chance: float = 0.0   ## 0..1, isabette 1 can yenileme ihtimali
var effects: Array = []   ## HitEffect listesi (isabette uygulanır)
var source: StringName = &""   ## &"melee" / &"ranged" / &"turret" (başarımlar için); boş = durum hasarı
