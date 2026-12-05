class_name PauseMenu
extends Control
## Duraklatma menüsü. process_mode = ALWAYS olduğu için ağaç duraklatılınca da çalışır.

@onready var resume_button: Button = %ResumeButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var stats_label: Label = %StatsLabel


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(close)
	main_menu_button.pressed.connect(_on_main_menu)


func open() -> void:
	if visible:
		return
	visible = true
	_refresh_stats()
	get_tree().paused = true
	Events.game_paused.emit(true)
	resume_button.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	Events.game_paused.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close()


func _on_main_menu() -> void:
	# Run kaydı son tamamlanan dalgada; devam edilince o dalga baştan oynanır.
	SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _refresh_stats() -> void:
	var player := Game.get_player()
	if player == null:
		stats_label.text = ""
		return
	var lines: Array[String] = [tr("PAUSE_STATS") + "  (" + tr("HUD_LEVEL").format({"n": RunState.level}) + ")", ""]
	lines.append("%s: %d" % [tr("STAT_MAX_HP"), int(player.max_hp)])
	for key in GameConst.STAT_KEYS:
		if key == &"max_hp":
			continue
		lines.append("%s: %s" % [tr(GameConst.STAT_NAME_KEYS[key]), LevelUpScreen.format_stat(key, player.stats.get_stat(key))])
	stats_label.text = "\n".join(lines)
