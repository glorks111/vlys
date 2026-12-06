class_name UltimateAbility
extends Resource
## Karakterin öfke yeteneği (ULTİ). Öfke barı dolunca HUD butonu / Q-E tuşu ile kullanılır.
## PlayerActions çalıştırır: activate() -> her kare tick() (false dönünce biter) -> end().
## Çizimler dünya koordinatında (PlayerActions top_level düğümü üzerine).

@export var name_key: String = ""
@export var color: Color = Color("ff7a4a")
@export var duration: float = 3.0

## Çalışma durumu PlayerActions.ult_state içinde tutulur (Resource paylaşılır)


func activate(_p: Player, _s: Dictionary) -> void:
	pass


## true = devam ediyor
func tick(_p: Player, s: Dictionary, delta: float) -> bool:
	s["t"] = float(s.get("t", 0.0)) + delta
	return s["t"] < duration


func end(_p: Player, _s: Dictionary) -> void:
	pass


func draw(_ci: CanvasItem, _p: Player, _s: Dictionary) -> void:
	pass


## Ulti hasarı: taban + stat ölçeği, genel hasar % ile
static func power(p: Player, base: float, melee: float, ranged: float) -> float:
	var v := base + p.stats.melee_damage * melee * p.melee_multiplier + p.stats.ranged_damage * ranged * p.ranged_multiplier
	return maxf(1.0, v * (1.0 + p.stats.damage_pct / 100.0) * (1.0 + 0.04 * RunState.wave))


static func hit(e: Enemy, amount: float, from: Vector2, knockback: float = 0.0) -> void:
	var info := HitInfo.new()
	info.amount = maxi(1, roundi(amount))
	info.direction = (e.global_position - from).normalized()
	info.knockback = knockback
	info.source = &"ultimate"
	Combat.apply_hit(e, info)
