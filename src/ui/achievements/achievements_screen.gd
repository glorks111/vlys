extends Control
## Başarımlar & Kilitler ekranı. İki sekme:
##   Başarımlar: 10 başarım, ilerleme, ödüller
##   Kilitler  : hayatta kalanlar, silahlar, ödül eşyaları, tehlike kademeleri (açık / kilitli + nasıl açılır)
## Altta test için "tüm kilitleri aç" anahtarı.

var _list: GridContainer
var _title: Label
var _test_button: Button
var _scroll: ScrollContainer
var _unlocks: VBoxContainer
var _tab: int = 0
var _tab_buttons: Array[Button] = []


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

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	_title = UiKit.label("", 36, UiKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	for i in 2:
		var tb := UiKit.button(tr("TAB_ACHIEVEMENTS" if i == 0 else "TAB_UNLOCKS"), 24, Vector2(230, 60))
		tb.pressed.connect(_set_tab.bind(i))
		top.add_child(tb)
		_tab_buttons.append(tb)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(content)
	_list = GridContainer.new()
	_list.columns = 2
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", 10)
	content.add_child(_list)
	_unlocks = VBoxContainer.new()
	_unlocks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unlocks.add_theme_constant_override("separation", 8)
	content.add_child(_unlocks)
	if "--unlocks-tab" in GameArgs.user():   # CI ekran görüntüsü
		_tab = 1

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


func _set_tab(i: int) -> void:
	UiSound.click()
	_tab = i
	_scroll.scroll_vertical = 0
	_refresh()


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for c in _unlocks.get_children():
		c.queue_free()
	_title.text = tr("ACH_TITLE").format({"n": Achievements.unlocked_count(), "m": Achievements.all().size()})
	for i in _tab_buttons.size():
		var col := Color("8a3a24") if i == _tab else Color("3a3438")
		var tb := _tab_buttons[i]
		tb.add_theme_stylebox_override("normal", UiKit.card_style(col.lightened(0.25), 0.0, 4, col))
	_list.visible = _tab == 0
	_unlocks.visible = _tab == 1
	if _tab == 0:
		for a in Achievements.all():
			_list.add_child(_card(a))
	else:
		_build_unlocks()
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
	if Achievements.reward_text(a) != "":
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


# ---------------- Kilitler sekmesi ----------------

func _build_unlocks() -> void:
	# Hayatta kalanlar
	var chars: Array = []
	for id in CharacterDB.IDS:
		var c := CharacterDB.get_character(id)
		var a := Achievements.requirement_for("character", id)
		chars.append({"node": UiKit.character_icon(c, 1.3), "offset": Vector2(0, 8), "name": tr(c.name_key),
			"open": CharacterDB.is_unlocked(c), "how": tr(a.name_key) if a else ""})
	_section(tr("UNLOCKS_CHARACTERS"), chars, 5)
	# Silahlar (her aile, Tier I simgesi)
	var weapons: Array = []
	for f in WeaponDB.FAMILIES:
		var d := WeaponDB.get_weapon(f, 1)
		if d == null:
			continue
		var a := Achievements.requirement_for("weapon", f)
		weapons.append({"node": UiKit.weapon_icon(d, 0.9), "offset": UiKit.weapon_offset(d) * 0.5, "name": tr(d.name_key),
			"open": Achievements.is_weapon_unlocked(f), "how": tr(a.name_key) if a else ""})
	_section(tr("UNLOCKS_WEAPONS"), weapons, 7)
	# Ödül eşyaları
	var items: Array = []
	for a in Achievements.all():
		for it_id in a.reward_items:
			var it := ItemDB.get_item(it_id)
			if it:
				items.append({"node": UiKit.item_icon(it, 0.8), "offset": Vector2.ZERO, "name": tr(it.name_key),
					"open": Achievements.is_item_unlocked(it_id), "how": tr(a.name_key)})
	_section(tr("UNLOCKS_ITEMS"), items, 7)
	# Tehlike kademeleri
	var dangers: Array = []
	var cfg := RunState.get_config()
	for i in cfg.danger_levels.size():
		var d := cfg.get_danger(i)
		var badge := Node2D.new()
		badge.draw.connect(func() -> void:
			badge.draw_circle(Vector2.ZERO, 26.0, UiKit.OUTLINE)
			badge.draw_circle(Vector2.ZERO, 22.0, d.color)
			var font := ThemeDB.fallback_font
			var t := str(d.level)
			var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			badge.draw_string_outline(font, Vector2(-w * 0.5, 11), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, UiKit.OUTLINE)
			badge.draw_string(font, Vector2(-w * 0.5, 11), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE))
		dangers.append({"node": badge, "offset": Vector2.ZERO, "name": tr(d.name_key).get_slice("·", 1).strip_edges(),
			"open": RunState.is_danger_unlocked(i), "how": tr("DANGER_LOCKED").format({"n": i - 1}) if i > 0 else ""})
	_section(tr("UNLOCKS_DANGER"), dangers, 9)


func _section(title: String, entries: Array, columns: int) -> void:
	var open := 0
	for e in entries:
		if e["open"]:
			open += 1
	var head := HBoxContainer.new()
	head.add_child(UiKit.label(title, 26, Color("ff7a4a"), HORIZONTAL_ALIGNMENT_LEFT))
	var cnt := UiKit.label("  " + tr("UNLOCKS_PROGRESS").format({"n": open, "m": entries.size()}), 20, Color("a6e05a"), HORIZONTAL_ALIGNMENT_LEFT)
	head.add_child(cnt)
	_unlocks.add_child(head)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_unlocks.add_child(grid)
	for e in entries:
		grid.add_child(_unlock_tile(e))


func _unlock_tile(e: Dictionary) -> Control:
	var open: bool = e["open"]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(160, 150)
	panel.add_theme_stylebox_override("panel", UiKit.card_style(Color("6e9a3a") if open else Color("4a4252"), 0.04 if open else 0.0, 3))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var icon := UiKit.icon_box(e["node"], Vector2(0, 84), e["offset"])
	if not open:
		icon.modulate = Color(0.12, 0.1, 0.14)
	box.add_child(icon)
	var name_label := UiKit.label(e["name"], 17, Color("e8e2da") if open else Color("8a8090"))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)
	if not open:
		var how := UiKit.label(tr("LOCKED") + (": " + e["how"] if e["how"] != "" else ""), 14, Color("ff9a9a"))
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(how)
	return panel


func _on_test_toggle() -> void:
	Achievements.set_test_unlock_all(not bool(SaveManager.meta.get("test_unlock_all", false)))
	_refresh()


func _on_back() -> void:
	SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
