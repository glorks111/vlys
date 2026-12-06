extends Control
## Ana menü (zombi kıyameti teması). Tamamı koddan kurulur:
##   MenuBackground (sis, kızıl ay, yıkık şehir, ufukta zombiler, küller)
##   TitleLogo (yıpranmış "DEADWAVE" + alt başlık)
##   ApocalypseButton'lar: [Devam Et] / OYNA / BAŞARIMLAR & KİLİTLER / AYARLAR / [Çıkış]
## Akış: OYNA -> Hayatta Kalan seçimi -> Tehlike Kademesi seçimi -> Başlangıç silahı -> oyun.

var _buttons: VBoxContainer
var _settings_open: bool = false


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	# İlk açılış: menü yerine doğrudan eğitim run'ına gir (yalnızca hiç oynamamış oyuncu; CI argümanlıyken değil)
	if not Tutorial.is_done() and GameArgs.user().is_empty() \
			and int(SaveManager.meta["stats"]["runs"]) == 0 and not SaveManager.has_run_save():
		Tutorial.start_run.call_deferred()
		return
	if GameArgs.has("--play"):   # Web ölçümü: ?play&test-wave=8&perf doğrudan oyuna girer
		get_tree().change_scene_to_file.call_deferred(GameConst.SCENE_GAME)
		return
	Sfx.music(&"menu")
	add_child(MenuBackground.new())

	var margin := SafeAreaMargin.new()
	margin.extra_margin = 4
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(pad)
	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 10)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(root)

	var logo := TitleLogo.new()
	logo.font_size = 100
	logo.subtitle = tr("MENU_SUBTITLE")
	root.add_child(logo)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 14)
	center.add_child(_buttons)

	if SaveManager.has_run_save():
		_add_button(tr("MENU_CONTINUE").to_upper(), ApocalypseButton.Icon.CONTINUE, _on_continue)
	_add_button(tr("MENU_PLAY").to_upper(), ApocalypseButton.Icon.PLAY, _on_play, true)
	# ikinci sıra: iki sütunlu küçük butonlar
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	_buttons.add_child(grid)
	_add_small(grid, tr("MENU_DAILY"), ApocalypseButton.Icon.DAILY, SceneRouter.go_to.bind(GameConst.SCENE_DAILY))
	_add_small(grid, tr("MENU_SHELTER"), ApocalypseButton.Icon.SHELTER, SceneRouter.go_to.bind(GameConst.SCENE_SHELTER))
	_add_small(grid, tr("MENU_CODEX"), ApocalypseButton.Icon.BOOK, SceneRouter.go_to.bind(GameConst.SCENE_CODEX))
	_add_small(grid, tr("MENU_UNLOCKS").format({"n": Achievements.unlocked_count(), "m": Achievements.all().size()}),
			ApocalypseButton.Icon.TROPHY, SceneRouter.go_to.bind(GameConst.SCENE_ACHIEVEMENTS))
	_add_small(grid, tr("MENU_SETTINGS").to_upper(), ApocalypseButton.Icon.GEAR, _open_settings)
	if not (OS.has_feature("mobile") or OS.has_feature("web")):   # mobilde/web'de çıkış gereksiz
		_add_small(grid, tr("MENU_QUIT").to_upper(), ApocalypseButton.Icon.EXIT, get_tree().quit)

	var version := UiKit.label(_version_text(), 18, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = -420
	version.offset_top = -34
	version.offset_right = -14
	version.offset_bottom = -8
	add_child(version)

	_intro(logo)
	if "--open-settings" in GameArgs.user():   # CI ekran görüntüsü
		_open_settings()


func _add_button(text_value: String, kind: ApocalypseButton.Icon, action: Callable, primary: bool = false) -> void:
	var b := ApocalypseButton.make(text_value, kind, primary)
	b.pressed.connect(action)
	_buttons.add_child(b)


func _add_small(parent: Container, text_value: String, kind: ApocalypseButton.Icon, action: Callable) -> void:
	var b := ApocalypseButton.make(text_value, kind)
	b.min_size = Vector2(420, 62)
	b.font_px = 24
	b.pressed.connect(action)
	parent.add_child(b)


## Açılış: logo yukarıdan süzülür, butonlar sırayla belirir
func _intro(logo: Control) -> void:
	logo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.7)
	var i := 0
	for b in _buttons.get_children():
		var c := b as Control
		c.modulate.a = 0.0
		var bt := create_tween()
		bt.tween_interval(0.25 + i * 0.08)
		bt.tween_property(c, "modulate:a", 1.0, 0.3)
		i += 1


func _on_play() -> void:
	SceneRouter.go_to(GameConst.SCENE_CHARACTER_SELECT)


func _on_continue() -> void:
	if RunState.load_from_disk():
		SceneRouter.go_to(GameConst.SCENE_GAME)


func _open_settings() -> void:
	if _settings_open:
		return
	_settings_open = true
	var p := SettingsPanel.new()
	p.closed.connect(func() -> void: _settings_open = false)
	add_child(p)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _settings_open:
		get_tree().quit()


## "v0.1.0 · abc1234" — derleme kimliği CI tarafından build_info.txt'ye yazılır.
func _version_text() -> String:
	var text := "v" + str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	if FileAccess.file_exists("res://build_info.txt"):
		text += " · " + FileAccess.get_file_as_string("res://build_info.txt").strip_edges()
	return text
