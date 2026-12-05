class_name GameCamera
extends Camera2D
## Oyuncuyu yumuşak takip eden kamera.
## - Hareket yönüne doğru hafif ileri bakar (look-ahead)
## - Arena sınırlarının çok dışını göstermez
## - Ekran sarsıntısı (Events.screen_shake_requested), Ayarlar'dan kapatılabilir

## Ekranda en az görünecek dünya alanı (piksel). Zoom her iki kenara göre hesaplanır,
## küçük olanı seçilir: telefon dik tutulsa bile karakter devleşmez.
## Küçültürseniz her şey büyür.
@export var visible_world_height: float = 640.0
@export var visible_world_width: float = 1138.0
@export var follow_speed: float = 9.0        ## büyüdükçe kamera daha sıkı takip eder
@export var look_ahead_distance: float = 70.0
@export var look_ahead_speed: float = 3.0
@export var limit_margin: float = 70.0      ## arena dışında görünecek boşluk
@export var max_shake_offset: float = 16.0
@export var max_shake_rotation: float = 0.02

var target: Player

var _look_ahead: Vector2 = Vector2.ZERO
var _trauma: float = 0.0
var _trauma_decay: float = 2.5


func _ready() -> void:
	position_smoothing_enabled = false   # yumuşatmayı kendimiz yapıyoruz
	ignore_rotation = false
	Events.screen_shake_requested.connect(shake)
	get_viewport().size_changed.connect(_update_zoom)
	_update_zoom()


func _update_zoom() -> void:
	var vp := get_viewport_rect().size
	var z := minf(vp.y / maxf(visible_world_height, 100.0), vp.x / maxf(visible_world_width, 100.0))
	zoom = Vector2(z, z)


func setup(p_target: Player, arena_rect: Rect2) -> void:
	target = p_target
	limit_left = int(arena_rect.position.x - limit_margin)
	limit_top = int(arena_rect.position.y - limit_margin)
	limit_right = int(arena_rect.end.x + limit_margin)
	limit_bottom = int(arena_rect.end.y + limit_margin)
	snap_to_target()


func snap_to_target() -> void:
	if target == null:
		return
	_look_ahead = Vector2.ZERO
	global_position = target.global_position
	reset_smoothing()
	reset_physics_interpolation()


## strength 0..1 (0.2 hafif, 0.5 orta, 1.0 çok güçlü), duration saniye
func shake(strength: float, duration: float = 0.3) -> void:
	if not Settings.screen_shake:
		return
	_trauma = minf(_trauma + strength, 1.0)
	_trauma_decay = 1.0 / maxf(duration, 0.05)


func _physics_process(delta: float) -> void:
	# Oyuncu fizik adımında hareket ettiği için kamera da fizik adımında izler;
	# fizik enterpolasyonu sayesinde 90/120 Hz ekranlarda da titremez.
	if target == null:
		return
	var vel_ratio := (target.velocity / maxf(target.max_speed, 1.0)).limit_length(1.0)
	var t_look := 1.0 - exp(-look_ahead_speed * delta)
	_look_ahead = _look_ahead.lerp(vel_ratio * look_ahead_distance, t_look)
	var desired := target.global_position + _look_ahead
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))


func _process(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(_trauma - _trauma_decay * delta, 0.0)
		var amount := _trauma * _trauma
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * max_shake_offset * amount
		rotation = randf_range(-1.0, 1.0) * max_shake_rotation * amount
	elif offset != Vector2.ZERO or rotation != 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
