@tool
class_name EntityVisual
extends Node2D
## Tüm varlık görsellerinin (oyuncu, düşman...) ortak arayüzü.
## Oyun kodu yalnızca bu metotları çağırır; görsel yer tutucu çizim de olsa,
## ileride Sprite2D / AnimatedSprite2D de olsa aynı arayüz korunur.

var flash: float = 0.0:
	set(v): flash = clampf(v, 0.0, 1.0); queue_redraw()
var facing: float = 1.0   ## 1 = sağa, -1 = sola bakıyor

var _flash_tween: Tween


func set_flash(amount: float) -> void:
	flash = amount


## Vurulunca kısa beyaz yanıp sönme
func hit_flash(duration: float = 0.12) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	flash = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "flash", 0.0, duration)


func set_facing(dir_x: float) -> void:
	if dir_x != 0.0 and signf(dir_x) != facing:
		facing = signf(dir_x)
		queue_redraw()


## velocity_ratio: hız / maks hız (0..1). Yürüme animasyonu için.
func set_motion(_velocity_ratio: Vector2) -> void:
	pass


## Rengi yanıp sönme miktarına göre beyaza karıştırır.
func _c(col: Color) -> Color:
	return col.lerp(Color.WHITE, flash)
