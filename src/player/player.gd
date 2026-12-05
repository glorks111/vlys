class_name Player
extends CharacterBody2D
## Oyuncu. Aşama 1'de: yer tutucu görünüm, can ve hasar alma.
## Aşama 2'de hareket + joystick, Aşama 3'te silah halkası eklenecek.

@export var base_max_hp: float = 10.0

var max_hp: float = 10.0
var hp: float = 10.0
var is_dead: bool = false

@onready var visual: PlaceholderShape = $Visual


func _ready() -> void:
	add_to_group(&"player")


## Dalga başında çağrılır: canı tazeler (ya da kayıttan gelen canı uygular).
func reset_for_wave(start_hp: float = -1.0) -> void:
	max_hp = base_max_hp
	hp = max_hp if start_hp < 0.0 else minf(start_hp, max_hp)
	is_dead = false
	Events.player_health_changed.emit(hp, max_hp)


func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	hp = maxf(hp - amount, 0.0)
	visual.hit_flash()
	Events.player_damaged.emit(amount)
	Events.player_health_changed.emit(hp, max_hp)
	if hp <= 0.0:
		is_dead = true
		Events.player_died.emit()


func heal(amount: float) -> void:
	if is_dead:
		return
	hp = minf(hp + amount, max_hp)
	Events.player_health_changed.emit(hp, max_hp)
