extends MetaScreen
## Sıralama ekranı (Megabonk tarzı): Yerel / Dünya sekmesi, karakter filtresi, oyuncu adı.
## Satırlar: sıra, ad, karakter, tehlike, dalga, öldürme, boss, skor. Son run vurgulanır.

const COLS := [[0.07, "RANK_COL_POS"], [0.25, "RANK_COL_NAME"], [0.16, "RANK_COL_CHAR"], [0.09, "RANK_COL_DANGER"],
	[0.09, "RANK_COL_WAVE"], [0.11, "RANK_COL_KILLS"], [0.08, "RANK_COL_BOSS"], [0.15, "RANK_COL_SCORE"]]

var _world: bool = false
var _weekly: bool = false   ## dünya tablosunun haftalık görünümü
var _char: String = ""
var _rows: VBoxContainer
var _tab_local: Button
var _tab_world: Button
var _tab_weekly: Button
var _status: Label
var _best: Label
var _name_edit: LineEdit


func _ready() -> void:
	build(tr("RANK_TITLE"), false)
	# üst satır: ad + sekmeler + karakter filtresi
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	content.add_child(top)
	top.add_child(UiKit.label(tr("RANK_NAME"), 22, Color("d8d0e0")))
	_name_edit = LineEdit.new()
	_name_edit.text = Leaderboard.player_name()
	_name_edit.max_length = 18
	_name_edit.custom_minimum_size = Vector2(230, 56)
	_name_edit.add_theme_font_size_override("font_size", 24)
	_name_edit.text_submitted.connect(func(_t: String) -> void: _save_name())
	top.add_child(_name_edit)
	var save := UiKit.button(tr("RANK_SAVE_NAME"), 22, Vector2(140, 56), Color("2f6f8f"))
	save.pressed.connect(_save_name)
	top.add_child(save)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	_tab_local = UiKit.button(tr("RANK_TAB_LOCAL"), 22, Vector2(140, 56))
	_tab_local.pressed.connect(_set_world.bind(false))
	top.add_child(_tab_local)
	_tab_world = UiKit.button(tr("RANK_TAB_WORLD"), 22, Vector2(140, 56))
	_tab_world.pressed.connect(_set_world.bind(true))
	top.add_child(_tab_world)
	_tab_weekly = UiKit.button(tr("RANK_TAB_WEEKLY"), 22, Vector2(150, 56))
	_tab_weekly.pressed.connect(_set_weekly)
	top.add_child(_tab_weekly)
	var filter := OptionButton.new()
	filter.custom_minimum_size = Vector2(200, 56)
	filter.add_theme_font_size_override("font_size", 22)
	filter.add_item(tr("RANK_ALL_CHARS"))
	filter.set_item_metadata(0, "")
	for id: String in CharacterDB.IDS:
		filter.add_item(tr(CharacterDB.get_character(id).name_key))
		filter.set_item_metadata(filter.item_count - 1, id)
	filter.item_selected.connect(func(i: int) -> void:
		_char = String(filter.get_item_metadata(i))
		_refresh())
	top.add_child(filter)

	_best = UiKit.label("", 24, UiKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	content.add_child(_best)
	content.add_child(_row_box(_header(), Color(0.55, 0.16, 0.12, 0.55)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 4)
	sc.add_child(_rows)
	_status = UiKit.label("", 22, Color("a8a0b0"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status)
	info_label.text = tr("RANK_INFO")
	_refresh()


func _save_name() -> void:
	var n := NickDialog.clean(_name_edit.text)
	if n.length() < NickDialog.MIN_LEN:
		_name_edit.text = Leaderboard.player_name()
		Sfx.play(&"deny")
		return
	Leaderboard.set_player_name(n)
	SaveManager.meta["name_set"] = true
	_name_edit.text = Leaderboard.player_name()
	_name_edit.release_focus()
	Sfx.play(&"buy")


func _set_world(on: bool) -> void:
	_world = on
	_weekly = false
	_refresh()


func _set_weekly() -> void:
	_world = true
	_weekly = true
	_refresh()


func _refresh() -> void:
	_tab_local.modulate = Color.WHITE if not _world else Color(1, 1, 1, 0.55)
	_tab_world.modulate = Color.WHITE if _world and not _weekly else Color(1, 1, 1, 0.55)
	_tab_weekly.modulate = Color.WHITE if _weekly else Color(1, 1, 1, 0.55)
	for c in _rows.get_children():
		c.queue_free()
	var mine := Leaderboard.filtered(_char)
	if mine.is_empty():
		_best.text = tr("RANK_NO_RUNS")
	else:
		var b: Dictionary = mine[0]
		_best.text = tr("RANK_YOUR_BEST").format({"score": UiKit.thousands(int(b["score"])), "wave": int(b["wave"])})
	if not _world:
		_fill(mine, true)
		_status.text = "" if not mine.is_empty() else tr("RANK_EMPTY")
		return
	if not OnlineBoard.enabled():
		_status.text = tr("RANK_WORLD_OFF")
		return
	_status.text = tr("RANK_LOADING")
	OnlineBoard.fetch(_char, func(ok: bool, rows: Array) -> void:
		if not is_inside_tree() or not _world:
			return
		_status.text = "" if ok and not rows.is_empty() else (tr("RANK_EMPTY") if ok else tr("RANK_WORLD_ERROR"))
		_fill(rows, false), Weekly.week_id() if _weekly else "")


func _fill(arr: Array, local: bool) -> void:
	var last := int(SaveManager.meta.get("last_rank_time", -1))
	var me := Leaderboard.player_name()
	var i := 0
	for e: Dictionary in arr:
		i += 1
		if i > 100:
			break
		var cid := String(e.get("char", ""))
		var c: CharacterData = CharacterDB.get_character(cid) if cid in CharacterDB.IDS else null
		var dz := RunState.get_config().get_danger(int(e.get("danger", 1)))
		var cells := [
			"#%d" % i, String(e.get("name", "?")), tr(c.name_key) if c else String(e.get("char", "?")),
			str(int(e.get("danger", 1))), str(int(e.get("wave", 0))), UiKit.thousands(int(e.get("kills", 0))),
			str(int(e.get("bosses", 0))), UiKit.thousands(int(e.get("score", 0))),
		]
		var highlight := (local and int(e.get("time", -2)) == last) or (not local and String(e.get("name", "")) == me)
		var col := Color("ffd84a") if i == 1 else (Color("d8dde6") if i == 2 else (Color("e0a070") if i == 3 else Color("e8e0f0")))
		var row := _cells(cells, col, dz.color)
		var bg := Color(0.45, 0.12, 0.10, 0.55) if highlight else Color(1, 1, 1, 0.05 if i % 2 == 0 else 0.0)
		_rows.add_child(_row_box(row, bg))


func _header() -> HBoxContainer:
	var names := []
	for col in COLS:
		names.append(tr(col[1]))
	return _cells(names, Color("c0b0a0"), Color("c0b0a0"))


func _cells(texts: Array, col: Color, danger_col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	for k in texts.size():
		var l := UiKit.label(str(texts[k]), 22, danger_col if k == 3 else col, HORIZONTAL_ALIGNMENT_LEFT if k == 1 or k == 2 else HORIZONTAL_ALIGNMENT_CENTER)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = float(COLS[k][0]) * 100.0
		l.clip_text = true
		hb.add_child(l)
	return hb


func _row_box(row: Control, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	p.add_child(row)
	return p
