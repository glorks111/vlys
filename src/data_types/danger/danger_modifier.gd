class_name DangerModifier
extends Resource
## Tehlike kademesine yeni bir mekanik ekler. Yeni mekanik = bu sınıftan türet + .tres'e ekle.
## Çağıranlar: WaveManager (wave_start, enemy_spawned), Game (enemy_died), DangerLevelData.


func apply_rules(_rules: Dictionary) -> void:
	pass


func wave_start(_wm: WaveManager, _wave: int) -> void:
	pass


func enemy_spawned(_enemy: Enemy) -> void:
	pass


func enemy_died(_enemy: Enemy, _pos: Vector2) -> void:
	pass


func is_night(_wave: int) -> bool:
	return false


func is_extra_elite_wave(_wave: int) -> bool:
	return false
