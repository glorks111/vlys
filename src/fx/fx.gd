class_name Fx
extends RefCounted
## Görsel efektleri havuzdan çıkarır. Hepsi Game.current.effects_root altına eklenir.

const DAMAGE_NUMBER := preload("res://src/fx/damage_number.tscn")
const EXPLOSION := preload("res://src/fx/explosion_fx.tscn")
const MAX_DAMAGE_NUMBERS := 60

static var _damage_number_count: int = 0


static func damage_number(at: Vector2, amount: int, is_crit: bool) -> void:
	if not Settings.damage_numbers or Game.current == null:
		return
	if _damage_number_count >= MAX_DAMAGE_NUMBERS:
		return
	var n := Pools.spawn(DAMAGE_NUMBER, Game.current.effects_root) as DamageNumber
	n.show_number(at, amount, is_crit)


## Genel uçan yazı (iyileşme "+1", "Kaçtı!", oyuncu hasarı...). Hasar sayısı ayarından bağımsız.
static func text(at: Vector2, msg: String, color: Color, big: bool = false) -> void:
	if Game.current == null or _damage_number_count >= MAX_DAMAGE_NUMBERS + 20:
		return
	var n := Pools.spawn(DAMAGE_NUMBER, Game.current.effects_root) as DamageNumber
	n.show_text(at, msg, color, big)


static func explosion(at: Vector2, radius: float) -> void:
	if Game.current == null:
		return
	var fx := Pools.spawn(EXPLOSION, Game.current.effects_root) as ExplosionFx
	fx.play(at, radius)


static func _number_spawned() -> void:
	_damage_number_count += 1


static func _number_freed() -> void:
	_damage_number_count = maxi(_damage_number_count - 1, 0)
