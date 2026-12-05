extends Control
## Run başlangıcı: 1) karakter seç  2) başlangıç silahını seç  -> oyun.
## Arayüz koddan kurulur (UiKit).

const CARD_SIZE := Vector2(226, 236)

var _selected: CharacterData
var _title: Label
var _content: VBoxContainer
var _info: Label
var _back: Button
var _next: Button
var _step: int = 0


func _ready() -> void:
	get_tree().paused = false
	var bg := ColorRect.new()
	bg.color = GameConst.COLOR_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := SafeAreaMargin.new()
	margin.extra_margin = 4
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	margin.add_child(pad)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	pad.add_child(root)

	_title = UiKit.label("", 42, UiKit.GOLD)
	root.add_child(_title)
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_content)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	root.add_child(bar)
	_back = UiKit.button(tr("BTN_BACK"), 26, Vector2(200, 72))
	_back.pressed.connect(_on_back)
	bar.add_child(_back)
	_info = UiKit.label("", 22, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_LEFT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_info)
	_next = UiKit.button(tr("BTN_NEXT"), 28, Vector2(240, 72), Color("2f8f4e"))
	_next.pressed.connect(_on_next)
	bar.add_child(_next)

	var last := String(SaveManager.meta.get("last_character", CharacterDB.DEFAULT_ID))
	_selected = CharacterDB.get_character(last)
	if not CharacterDB.is_unlocked(_selected):
		_selected = CharacterDB.get_character(CharacterDB.DEFAULT_ID)
	_show_characters()


func _clear() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()


# ---------------- 1) Karakter ----------------

func _show_characters() -> void:
	_step = 0
	_clear()
	_title.text = tr("SELECT_CHARACTER")
	_next.visible = true
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var center := CenterContainer.new()
	center.add_child(grid)
	_content.add_child(center)
	for id in CharacterDB.IDS:
		grid.add_child(_character_card(CharacterDB.get_character(id)))
	_update_info()


func _character_card(c: CharacterData) -> Control:
	var unlocked := CharacterDB.is_unlocked(c)
	var sel := c == _selected
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD_SIZE
	var border := UiKit.GOLD if sel else c.color.lightened(0.2)
	b.add_theme_stylebox_override("normal", UiKit.card_style(border, 0.12 if sel else 0.0, 7 if sel else 4))
	b.add_theme_stylebox_override("hover", UiKit.card_style(border, 0.1, 7 if sel else 4))
	b.add_theme_stylebox_override("pressed", UiKit.card_style(UiKit.GOLD, 0.18, 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon := UiKit.icon_box(UiKit.character_icon(c, 2.0), CARD_SIZE, Vector2(0, -12))
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	if not unlocked:
		icon.modulate = Color(0.15, 0.12, 0.2)
	b.add_child(icon)
	var name_label := UiKit.label(tr(c.name_key), 26)
	name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name_label.offset_top = -44
	name_label.offset_bottom = -8
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(name_label)
	if not unlocked:
		var lock := UiKit.label(tr("LOCKED"), 22, Color("ff9a9a"))
		lock.set_anchors_preset(Control.PRESET_TOP_WIDE)
		lock.offset_top = 10
		lock.offset_bottom = 40
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
	b.pressed.connect(_on_character_pressed.bind(c))
	return b


func _on_character_pressed(c: CharacterData) -> void:
	if _selected == c and CharacterDB.is_unlocked(c):
		_on_next()   # ikinci dokunuş = seç
		return
	_selected = c
	_show_characters()


func _update_info() -> void:
	var unlocked := CharacterDB.is_unlocked(_selected)
	var text := "%s: %s" % [tr(_selected.name_key), tr(_selected.desc_key)]
	if not unlocked:
		text += "\n" + tr("LOCKED") + " - " + CharacterDB.unlock_text(_selected)
	_info.text = text
	_next.disabled = not unlocked


# ---------------- 2) Başlangıç silahı ----------------

func _show_weapons() -> void:
	_step = 1
	_clear()
	_title.text = tr("SELECT_WEAPON")
	_next.visible = false
	_info.text = "%s: %s" % [tr(_selected.name_key), tr(_selected.desc_key)]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_content.add_child(row)
	for family in _selected.starting_weapon_options:
		var data := WeaponDB.get_weapon(family, 1)
		if data == null:
			continue
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 380)
		var col := Color("ffcf4a")
		b.add_theme_stylebox_override("normal", UiKit.card_style(col.darkened(0.2)))
		b.add_theme_stylebox_override("hover", UiKit.card_style(col, 0.1))
		b.add_theme_stylebox_override("pressed", UiKit.card_style(col, 0.2))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 10
		box.offset_right = -10
		box.offset_top = 12
		box.offset_bottom = -12
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)
		box.add_child(UiKit.label(tr(data.name_key), 30))
		box.add_child(UiKit.icon_box(UiKit.weapon_icon(data, 1.8), Vector2(0, 110), UiKit.weapon_offset(data)))
		var desc := UiKit.label(UiKit.weapon_desc(data), 20, Color("e8e0f0"))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(desc)
		for c in box.get_children():
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.pressed.connect(_start_run.bind(family))
		row.add_child(b)


func _start_run(family: String) -> void:
	SaveManager.meta["last_character"] = String(_selected.id)
	SaveManager.save_meta()
	RunState.start_new_run(_selected.id, 0)
	RunState.add_weapon(family, 1)
	SceneRouter.go_to(GameConst.SCENE_GAME)


func _on_next() -> void:
	if _step == 0 and CharacterDB.is_unlocked(_selected):
		_show_weapons()


func _on_back() -> void:
	if _step == 1:
		_show_characters()
	else:
		SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
