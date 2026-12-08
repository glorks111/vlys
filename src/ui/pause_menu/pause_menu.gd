class_name PauseMenu
extends Control
## Duraklatma menüsü. process_mode = ALWAYS olduğu için ağaç duraklatılınca da çalışır.

@onready var resume_button: Button = %ResumeButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var stats_label: Label = %StatsLabel

var _settings: SettingsPanel
var _slots: WeaponSlots


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(close)
	main_menu_button.pressed.connect(_on_main_menu)
	var settings_button := main_menu_button.duplicate(0) as Button
	settings_button.unique_name_in_owner = false
	settings_button.text = tr("MENU_SETTINGS")
	resume_button.add_sibling(settings_button)
	settings_button.pressed.connect(_open_settings)
	# Silahlar: dokun -> tüm özellikler (yalnızca bakılır; satış mağazada)
	var row := $Center/Row
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	$Center/Row/Box.add_theme_constant_override("separation", 14)
	$Center/Row/Box/Title.add_theme_font_size_override("font_size", 52)
	stats_label.add_theme_font_size_override("font_size", 17)
	stats_label.add_theme_constant_override("line_spacing", 0)
	for b: Button in [resume_button, main_menu_button, settings_button]:
		b.custom_minimum_size = Vector2(380, 76)
	$Center.add_child(col)
	row.reparent(col)
	_slots = WeaponSlots.new(false, Vector2(96, 84))
	col.add_child(_slots)


func _open_settings() -> void:
	if is_instance_valid(_settings):
		return
	_settings = SettingsPanel.new()
	add_child(_settings)


func open() -> void:
	if visible:
		return
	visible = true
	_refresh_stats()
	_slots.selected = -1
	_slots.refresh()
	get_tree().paused = true
	Events.game_paused.emit(true)
	resume_button.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	Events.game_paused.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause") and not is_instance_valid(_settings):
		close()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and not is_instance_valid(_settings):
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
