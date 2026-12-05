extends Control
## Ana menü. Aşama 8'de karakter/zorluk seçimi, ayarlar, meta mağaza eklenecek.

@onready var play_button: Button = %PlayButton
@onready var continue_button: Button = %ContinueButton
@onready var quit_button: Button = %QuitButton
@onready var gems_label: Label = %GemsLabel
@onready var version_label: Label = %VersionLabel


func _ready() -> void:
	get_tree().paused = false
	continue_button.visible = SaveManager.has_run_save()
	quit_button.visible = not (OS.has_feature("mobile") or OS.has_feature("web"))   # mobil ve web'de çıkış butonu gereksiz
	gems_label.text = tr("MENU_GEMS").format({"n": int(SaveManager.meta.get("gems", 0))})

	version_label.text = _version_text()
	var mascot := get_node_or_null("Mascot") as AdventurerVisual
	if mascot:
		mascot.apply_character(CharacterDB.get_character(String(SaveManager.meta.get("last_character", CharacterDB.DEFAULT_ID))))

	play_button.pressed.connect(_on_play)
	continue_button.pressed.connect(_on_continue)
	quit_button.pressed.connect(get_tree().quit)
	(continue_button if continue_button.visible else play_button).grab_focus()


func _on_play() -> void:
	# TODO Aşama 8: zorluk seçimi
	SceneRouter.go_to(GameConst.SCENE_CHARACTER_SELECT)


func _on_continue() -> void:
	if RunState.load_from_disk():
		SceneRouter.go_to(GameConst.SCENE_GAME)
	else:
		continue_button.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


## "v0.1.0 · abc1234" — derleme kimliği CI tarafından build_info.txt'ye yazılır.
func _version_text() -> String:
	var text := "v" + str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	if FileAccess.file_exists("res://build_info.txt"):
		text += " · " + FileAccess.get_file_as_string("res://build_info.txt").strip_edges()
	return text
