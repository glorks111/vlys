class_name PauseMenu
extends Control
## Duraklatma menüsü. process_mode = ALWAYS olduğu için ağaç duraklatılınca da çalışır.

@onready var resume_button: Button = %ResumeButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(close)
	main_menu_button.pressed.connect(_on_main_menu)


func open() -> void:
	if visible:
		return
	visible = true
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
