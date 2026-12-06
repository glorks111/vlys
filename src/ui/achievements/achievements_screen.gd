extends Control
## Başarımlar ekranı: 10 başarım, ilerleme, ödüller + test için "tüm kilitleri aç" anahtarı.

var _list: GridContainer
var _title: Label
var _test_button: Button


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
	root.add_theme_constant_override("separation", 10)
	pad.add_child(root)

	_title = UiKit.label("", 40, UiKit.GOLD)
	root.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = GridContainer.new()
	_list.columns = 2
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_list)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	root.add_child(bar)
	var back := UiKit.button(tr("BTN_BACK"), 26, Vector2(200, 68))
	back.pressed.connect(_on_back)
	bar.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_test_button = UiKit.button("", 20, Vector2(380, 68), Color("5a4a70"))
	_test_button.pressed.connect(_on_test_toggle)
	bar.add_child(_test_button)
	_refresh()


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	_title.text = tr("ACH_TITLE").format({"n": Achievements.unlocked_count(), "m": Achievements.all().size()})
	for a in Achievements.all():
		_list.add_child(_card(a))
	var on := Achievements.unlock_all_for_test()
	_test_button.text = tr("ACH_TEST_ON" if on else "ACH_TEST_OFF")
	_test_button.disabled = GameConst.TEST_UNLOCK_ALL


func _card(a: AchievementData) -> Control:
	var done := Achievements.is_unlocked(a.id)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 128)
	panel.add_theme_stylebox_override("panel", UiKit.card_style(a.color if done else Color("4a4252"), 0.08 if done else 0.0, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_medal(a, done))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	box.add_child(UiKit.label(tr(a.name_key), 24, a.color if done else Color("c8c0d0"), HORIZONTAL_ALIGNMENT_LEFT))
	var desc := UiKit.label(tr(a.desc_key), 17, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_LEFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)
	box.add_child(UiKit.label(tr("ACH_REWARD").format({"r": Achievements.reward_text(a)}), 17, Color("ffd98a"), HORIZONTAL_ALIGNMENT_LEFT))
	if done:
		box.add_child(UiKit.label(tr("ACH_DONE"), 17, Color("8fe08a"), HORIZONTAL_ALIGNMENT_LEFT))
	elif a.show_progress and a.target > 1:
		var bar := ProgressBar.new()
		bar.max_value = a.target
		bar.value = mini(Achievements.progress(a), a.target)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		var hb := HBoxContainer.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(bar)
		hb.add_child(UiKit.label("%d / %d" % [mini(Achievements.progress(a), a.target), a.target], 16, Color("c8c0d0")))
		box.add_child(hb)
	return panel


## Madalya: açıldıysa renkli, değilse gri kilit
func _medal(a: AchievementData, done: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(72, 0)
	c.draw.connect(func() -> void:
		var p := Vector2(36, c.size.y * 0.5)
		var col := a.color if done else Color("4a4252")
		c.draw_line(p + Vector2(-10, -34), p + Vector2(-4, -10), Color("b8343c") if done else Color("3a3440"), 8.0)
		c.draw_line(p + Vector2(10, -34), p + Vector2(4, -10), Color("3a6fc0") if done else Color("3a3440"), 8.0)
		c.draw_circle(p + Vector2(0, 6), 25.0, UiKit.OUTLINE)
		c.draw_circle(p + Vector2(0, 6), 21.0, col)
		c.draw_circle(p + Vector2(0, 6), 13.0, col.darkened(0.25))
		if done:
			c.draw_circle(p + Vector2(-6, 0), 4.0, Color(1, 1, 1, 0.5))
		else:   # kilit
			c.draw_rect(Rect2(p + Vector2(-8, 4), Vector2(16, 12)), Color("8a8090"))
			c.draw_arc(p + Vector2(0, 4), 6.0, PI, TAU, 10, Color("8a8090"), 3.0))
	return c


func _on_test_toggle() -> void:
	Achievements.set_test_unlock_all(not bool(SaveManager.meta.get("test_unlock_all", false)))
	_refresh()


func _on_back() -> void:
	SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
