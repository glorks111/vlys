extends Control
## Run başlangıcı: 1) karakter  2) tehlike kademesi  3) harita  4) başlangıç silahı  -> oyun.
## Arayüz koddan kurulur (UiKit).

const CARD_SIZE := Vector2(166, 196)   # 13 karakter: 7 sütun × 2 satır
const DANGER_CARD_SIZE := Vector2(300, 212)   ## 8 kademe: 4 + 4

var _selected: CharacterData
var _title: Label
var _content: VBoxContainer
var _info: Label
var _back: Button
var _next: Button
var _step: int = 0
var _danger: int = 1
var _map: String = "city"
var _weekly: Dictionary = {}   ## haftalık meydan okuma: tehlike + harita sabit, yalnız karakter + silah seçilir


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
	var cfg0 := RunState.get_config()
	_danger = clampi(int(SaveManager.meta.get("last_danger", 0)), cfg0.min_danger(), cfg0.max_danger())
	if not RunState.is_danger_unlocked(_danger):
		_danger = cfg0.min_danger()
	_map = String(SaveManager.meta.get("last_map", "city"))
	if not _map in MapDB.IDS:
		_map = "city"
	if Weekly.pending or GameArgs.has("--weekly-select"):   # CI: haftalık karakter seçimi
		_weekly = Weekly.setup()
		_danger = int(_weekly["danger"])
		_map = String(_weekly["map"])
	if "--map-step" in GameArgs.user():
		_show_maps()
	elif "--danger-step" in GameArgs.user():   # CI ekran görüntüsü
		_danger = 4
		_show_dangers()
	else:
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
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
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
	var icon := UiKit.icon_box(UiKit.character_icon(c, 1.5), CARD_SIZE, Vector2(0, -14))
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	if not unlocked:
		icon.modulate = Color(0.15, 0.12, 0.2)
	b.add_child(icon)
	var name_label := UiKit.label(tr(c.name_key), 21)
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
	var best := int((SaveManager.meta.get("character_best_danger", {}) as Dictionary).get(String(c.id), -1))
	if unlocked and best >= 0:   # bu karakterle kazanılan en yüksek tehlike kademesi
		var badge := UiKit.label("★%d" % best, 22, RunState.get_config().get_danger(best).color)
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -60
		badge.offset_right = -10
		badge.offset_top = 8
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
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
	var text := "%s: %s%s" % [tr(_selected.name_key), tr(_selected.desc_key), _ult_text(_selected)]
	if not unlocked:
		text += "\n" + tr("LOCKED") + " - " + CharacterDB.unlock_text(_selected)
	_info.text = text
	_next.disabled = not unlocked


# ---------------- 2) Tehlike kademesi ----------------

func _show_dangers() -> void:
	_step = 1
	_clear()
	_title.text = tr("SELECT_DANGER")
	_next.visible = true
	# Satırlar ortalı (8 kart: 4 + 4)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	var center := CenterContainer.new()
	center.add_child(rows)
	_content.add_child(center)
	var cfg := RunState.get_config()
	var row: HBoxContainer = null
	for i in range(cfg.min_danger(), cfg.danger_levels.size()):
		if row == null or row.get_child_count() >= 4:
			row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 14)
			rows.add_child(row)
		row.add_child(_danger_card(cfg.get_danger(i)))
	_update_danger_info()


func _danger_card(d: DangerLevelData) -> Control:
	var unlocked := RunState.is_danger_unlocked(d.level)
	var sel := d.level == _danger
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = DANGER_CARD_SIZE
	var border := UiKit.GOLD if sel else d.color.darkened(0.25)
	b.add_theme_stylebox_override("normal", UiKit.card_style(border, 0.12 if sel else 0.0, 7 if sel else 4))
	b.add_theme_stylebox_override("hover", UiKit.card_style(border, 0.1, 7 if sel else 4))
	b.add_theme_stylebox_override("pressed", UiKit.card_style(UiKit.GOLD, 0.18, 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 14
	box.offset_right = -14
	box.offset_top = 10
	box.offset_bottom = -10
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	box.add_child(_skulls(d))
	var nm := UiKit.label(tr(d.name_key), 21, d.color if unlocked else Color("8a8090"))
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(nm)
	var desc := UiKit.label(tr(d.desc_key) if unlocked else tr("DANGER_LOCKED").format({"n": d.level - 1}), 16,
			Color("e8e0f0") if unlocked else Color("ff9a9a"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	for c in box.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		b.modulate = Color(0.7, 0.65, 0.75)
	b.pressed.connect(_on_danger_pressed.bind(d.level))
	return b


## Kademe göstergesi: dolu/boş kafatası benzeri yuvarlaklar
func _skulls(d: DangerLevelData) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(0, 26)
	row.draw.connect(func() -> void:
		var max_level := RunState.get_config().max_danger()
		for i in max_level:
			var p := Vector2(12.0 + i * 27.0, 13.0)
			var on := i < d.level
			row.draw_circle(p, 10.5, Color("1a1418"))
			row.draw_circle(p, 8.0, d.color if on else Color("3a3440"))
			if on:
				row.draw_circle(p + Vector2(-3, -1), 2.2, Color("1a1418"))
				row.draw_circle(p + Vector2(3, -1), 2.2, Color("1a1418"))
				row.draw_rect(Rect2(p + Vector2(-2.5, 3), Vector2(5, 2.5)), Color("1a1418")))
	return row


func _on_danger_pressed(level: int) -> void:
	if _danger == level and RunState.is_danger_unlocked(level):
		_on_next()
		return
	_danger = level
	_show_dangers()


func _update_danger_info() -> void:
	var d := RunState.get_config().get_danger(_danger)
	var pct := func(v: float) -> int: return roundi((v - 1.0) * 100.0)
	var text := tr("DANGER_STATS").format({"hp": pct.call(d.enemy_hp_multiplier), "dmg": pct.call(d.enemy_damage_multiplier),
			"sp": pct.call(d.spawn_rate_multiplier), "mat": pct.call(d.material_multiplier)})
	if d.level > 1:
		text += "\n" + tr("DANGER_CUMULATIVE")
	_info.text = text
	_next.disabled = not RunState.is_danger_unlocked(_danger)


# ---------------- 3) Harita ----------------

func _show_maps() -> void:
	_step = 2
	_clear()
	_title.text = tr("SELECT_MAP")
	_next.visible = true
	_next.disabled = false
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	var center := CenterContainer.new()
	center.add_child(grid)
	_content.add_child(center)
	for id in MapDB.IDS:
		grid.add_child(_map_card(MapDB.get_map(id)))
	var m := MapDB.get_map(_map)
	_info.text = "%s: %s" % [tr(m.name_key), tr(m.desc_key)]


func _map_card(m: MapTheme) -> Control:
	var sel := String(m.id) == _map
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(226, 300)
	var border := UiKit.GOLD if sel else m.accent.darkened(0.3)
	b.add_theme_stylebox_override("normal", UiKit.card_style(border, 0.12 if sel else 0.0, 7 if sel else 4))
	b.add_theme_stylebox_override("hover", UiKit.card_style(border, 0.1, 7 if sel else 4))
	b.add_theme_stylebox_override("pressed", UiKit.card_style(UiKit.GOLD, 0.18, 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_right = -12
	box.offset_top = 12
	box.offset_bottom = -12
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(0, 150)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.draw.connect(_draw_map_preview.bind(preview, m))
	box.add_child(preview)
	box.add_child(UiKit.label(tr(m.name_key), 24, m.accent))
	var desc := UiKit.label(tr(m.desc_key), 15, Color("e8e0f0"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(desc)
	b.pressed.connect(_on_map_pressed.bind(String(m.id)))
	return b


## Haritanın küçük önizlemesi (zemin renkleri + tema simgeleri)
func _draw_map_preview(c: Control, m: MapTheme) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(r, m.ground_a)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(m.id))
	for i in 30:
		c.draw_circle(Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y), rng.randf_range(4, 14), m.ground_b)
	match m.style:
		MapTheme.Style.CITY:
			c.draw_line(Vector2(0, r.size.y * 0.45), Vector2(r.size.x, r.size.y * 0.45), Color(0.8, 0.65, 0.3, 0.6), 4.0)
			c.draw_line(Vector2(r.size.x * 0.6, 0), Vector2(r.size.x * 0.6, r.size.y), Color(0.8, 0.65, 0.3, 0.6), 4.0)
		MapTheme.Style.HOSPITAL:
			var cc := r.size / 2.0
			c.draw_rect(Rect2(cc + Vector2(-10, -32), Vector2(20, 64)), Color(0.85, 0.2, 0.2))
			c.draw_rect(Rect2(cc + Vector2(-32, -10), Vector2(64, 20)), Color(0.85, 0.2, 0.2))
		MapTheme.Style.MALL:
			for k in 6:
				c.draw_line(Vector2(20 + k * 32, 30), Vector2(20 + k * 32, 90), Color(1, 1, 1, 0.5), 3.0)
			c.draw_rect(Rect2(10, 110, r.size.x - 20, 24), Color(0.95, 0.55, 0.25, 0.5))
		MapTheme.Style.FOREST:
			for k in 7:
				var tp := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
				c.draw_circle(tp, 16.0, Color(0.15, 0.28, 0.1))
				c.draw_circle(tp + Vector2(-4, -4), 9.0, Color(0.22, 0.36, 0.14))
		MapTheme.Style.HIGHWAY:
			c.draw_rect(Rect2(0, r.size.y * 0.47, r.size.x, 8), Color(0.45, 0.45, 0.45))
			for k in 6:
				c.draw_line(Vector2(k * 40, r.size.y * 0.25), Vector2(k * 40 + 20, r.size.y * 0.25), Color(1, 1, 1, 0.6), 3.0)
				c.draw_line(Vector2(k * 40, r.size.y * 0.75), Vector2(k * 40 + 20, r.size.y * 0.75), Color(1, 1, 1, 0.6), 3.0)
	# varil ve araba simgeleri
	c.draw_rect(Rect2(r.size.x * 0.75, r.size.y * 0.15, 30, 16), Color(0.35, 0.42, 0.52))
	c.draw_circle(Vector2(r.size.x * 0.2, r.size.y * 0.8), 7.0, Color(0.7, 0.15, 0.12))
	c.draw_rect(r, Color(0, 0, 0, 0.8), false, 3.0)


func _on_map_pressed(id: String) -> void:
	if _map == id:
		_on_next()
		return
	_map = id
	_show_maps()


# ---------------- 4) Başlangıç silahı ----------------

func _show_weapons() -> void:
	_step = 3
	_clear()
	_title.text = tr("SELECT_WEAPON")
	_next.visible = false
	_info.text = "%s: %s%s" % [tr(_selected.name_key), tr(_selected.desc_key), _ult_text(_selected)]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_content.add_child(row)
	var options := []
	for family in _selected.starting_weapon_options:
		if Achievements.is_weapon_unlocked(family):
			options.append(family)
	if options.is_empty():
		options = Array(_selected.starting_weapon_options)
	for family in options:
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
	if not _weekly.is_empty():
		RunState.start_new_run(_selected.id, int(_weekly["danger"]))
		Weekly.begin_run(_weekly)
		RunState.add_weapon(family, 1)
		SceneRouter.go_to(GameConst.SCENE_GAME)
		return
	SaveManager.meta["last_character"] = String(_selected.id)
	SaveManager.meta["last_danger"] = _danger
	SaveManager.meta["last_map"] = _map
	SaveManager.save_meta()
	RunState.start_new_run(_selected.id, _danger)
	RunState.map_id = _map
	RunState.add_weapon(family, 1)
	SceneRouter.go_to(GameConst.SCENE_GAME)


func _on_next() -> void:
	if _step == 0 and CharacterDB.is_unlocked(_selected) and not _weekly.is_empty():
		_show_weapons()
	elif _step == 0 and CharacterDB.is_unlocked(_selected):
		_show_dangers()
	elif _step == 1 and RunState.is_danger_unlocked(_danger):
		_show_maps()
	elif _step == 2:
		_show_weapons()


func _on_back() -> void:
	if _step == 3 and not _weekly.is_empty():
		_show_characters()
	elif _step == 0 and not _weekly.is_empty():
		Weekly.pending = false
		SceneRouter.go_to(GameConst.SCENE_WEEKLY)
	elif _step == 3:
		_show_maps()
	elif _step == 2:
		_show_dangers()
	elif _step == 1:
		_show_characters()
	else:
		SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()


func _ult_text(c: CharacterData) -> String:
	if c == null or c.ultimate == null:
		return ""
	return "  |  %s: %s" % [tr("HUD_ULT"), tr(c.ultimate.name_key).trim_suffix("!")]
