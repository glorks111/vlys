class_name Player
extends CharacterBody2D
## Oyuncu: joystick (veya klavye) ile hareket, can, hasar alma.
## Silah halkası Aşama 3'te, statların tamamı Aşama 5'te bağlanacak.

@export_group("Hareket")
@export var base_move_speed: float = 330.0   ## piksel/sn (Hareket Hızı % ile çarpılır)
@export var acceleration: float = 3200.0     ## yüksek = daha keskin kontrol
@export var deceleration: float = 2600.0

@export_group("Can")
@export var base_max_hp: float = 10.0
@export var invulnerability_time: float = 0.35   ## hasar sonrası kısa dokunulmazlık

var move_speed_pct: float = 0.0    ## statlardan gelir (Aşama 5)
var max_speed: float = 330.0       ## kamera ve animasyon bu değeri okur
var max_hp: float = 10.0
var hp: float = 10.0
var is_dead: bool = false
var controls_enabled: bool = true
var joystick: VirtualJoystick

var _invuln_timer: float = 0.0

@onready var visual: EntityVisual = $Visual


func _ready() -> void:
	add_to_group(&"player")
	_recalculate_speed()


func _physics_process(delta: float) -> void:
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)

	var dir := get_input_direction() if (controls_enabled and not is_dead) else Vector2.ZERO
	var target_velocity := dir * max_speed
	var rate := acceleration if dir != Vector2.ZERO else deceleration
	velocity = velocity.move_toward(target_velocity, rate * delta)
	move_and_slide()

	visual.set_motion(velocity / maxf(max_speed, 1.0))
	if absf(velocity.x) > 8.0:
		visual.set_facing(velocity.x)


## Joystick > klavye (masaüstü/web testi için). Uzunluk 0..1 (analog).
func get_input_direction() -> Vector2:
	var dir := Vector2.ZERO
	if joystick != null:
		dir = joystick.get_vector()
	if dir == Vector2.ZERO:
		dir = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return dir.limit_length(1.0)


func set_controls_enabled(value: bool) -> void:
	controls_enabled = value
	if joystick != null:
		joystick.enabled = value


func set_move_speed_pct(value: float) -> void:
	move_speed_pct = value
	_recalculate_speed()


func _recalculate_speed() -> void:
	max_speed = base_move_speed * maxf(1.0 + move_speed_pct / 100.0, 0.2)


## Dalga başında çağrılır: canı tazeler (ya da kayıttan gelen canı uygular).
func reset_for_wave(start_hp: float = -1.0) -> void:
	max_hp = base_max_hp
	hp = max_hp if start_hp < 0.0 else minf(start_hp, max_hp)
	is_dead = false
	_invuln_timer = 0.0
	Events.player_health_changed.emit(hp, max_hp)


func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0 or _invuln_timer > 0.0:
		return
	_invuln_timer = invulnerability_time
	hp = maxf(hp - amount, 0.0)
	visual.hit_flash()
	Events.player_damaged.emit(amount)
	Events.player_health_changed.emit(hp, max_hp)
	Events.screen_shake_requested.emit(0.35, 0.25)
	Settings.vibrate(40)
	if hp <= 0.0:
		is_dead = true
		Events.player_died.emit()


func heal(amount: float) -> void:
	if is_dead:
		return
	hp = minf(hp + amount, max_hp)
	Events.player_health_changed.emit(hp, max_hp)
