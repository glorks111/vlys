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


static var _last_crit_shake_ms: int = 0


## Kritik vuruş: kıvılcım + seyrek küçük ekran sarsıntısı
static func crit(at: Vector2) -> void:
	if Game.current == null:
		return
	CritSpark.spawn(Game.current.effects_root, at + Vector2(randf_range(-8, 8), -24.0 + randf_range(-8, 8)))
	var now := Time.get_ticks_msec()
	if now - _last_crit_shake_ms > 220:
		_last_crit_shake_ms = now
		Events.screen_shake_requested.emit(0.12, 0.08)


static func explosion(at: Vector2, radius: float) -> void:
	if Game.current == null:
		return
	var fx := Pools.spawn(EXPLOSION, Game.current.effects_root) as ExplosionFx
	fx.play(at, radius)
	Sfx.play(&"explosion", -6.0 if radius < 110.0 else 0.0, clampf(110.0 / maxf(radius, 1.0), 0.75, 1.3))


static func _number_spawned() -> void:
	_damage_number_count += 1


static func _number_freed() -> void:
	_damage_number_count = maxi(_damage_number_count - 1, 0)
