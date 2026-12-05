class_name NightMod
extends DangerModifier
## Kademe 4: belirli dalgalar gece olur; görüş oyuncunun etrafındaki ışıkla sınırlanır.
## (Doğma uyarısının kısalması ve mağaza zammı DangerLevelData çarpanlarındadır.)

@export var first_wave: int = 11
@export var last_wave: int = 19
@export var odd_waves_only: bool = true
@export var vision_radius: float = 420.0
@export var endless_nights: bool = true   ## sonsuz modda da tek dalgalar gece


func apply_rules(rules: Dictionary) -> void:
	rules["vision_radius"] = vision_radius


func is_night(wave: int) -> bool:
	if odd_waves_only and wave % 2 == 0:
		return false
	if wave >= first_wave and wave <= last_wave:
		return true
	return endless_nights and wave > RunState.get_config().total_waves
