class_name GameFeel
## Vuruş hissi: kısa "hitstop" (oyun bir anlığına durur) ve titreşim.
## Kombo yavaş çekimi gibi başka bir zaman ölçeği etkinse karışmaz.

static var _active: bool = false


## duration: gerçek zaman (sn). Ağır vuruşlarda (elit/boss öldürme, oyuncu hasarı) kullanılır.
static func hitstop(duration: float, scale: float = 0.05) -> void:
	if _active or not is_equal_approx(Engine.time_scale, 1.0):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.paused:
		return
	_active = true
	Engine.time_scale = scale
	tree.create_timer(duration, true, false, true).timeout.connect(func() -> void:
		if is_equal_approx(Engine.time_scale, scale):
			Engine.time_scale = 1.0
		_active = false)
