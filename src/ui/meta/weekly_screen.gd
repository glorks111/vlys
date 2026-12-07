extends MetaScreen
## Haftalık Meydan Okuma: bu haftanın harita/tehlike/kuralları, kalan süre, haftalık rekorun, dünya ilk 10, Başla.
## Başla -> karakter seçimi (yalnız karakter + silah; harita ve tehlike sabit).

var _board: VBoxContainer
var _board_status: Label


func _ready() -> void:
	build(tr("WEEKLY_TITLE"))
	var d := Weekly.setup()
	var head := UiKit.label(tr("WEEKLY_HEAD").format({"range": Weekly.date_range(), "left": _left_text(Weekly.seconds_left())}), 24, Color("e8e0f0"))
	content.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	var m := MapDB.get_map(d["map"])
	var danger := RunState.get_config().get_danger(int(d["danger"]))
	row.add_child(_tile(tr("DAILY_MAP"), tr(m.name_key), "", m.accent))
	row.add_child(_tile(tr("DAILY_DANGER"), tr(danger.name_key), "", danger.color))
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row2)
	for mut: StringName in d["mutators"]:
		var t := _tile(tr("WEEKLY_RULE"), Weekly.mutator_name(mut), Weekly.mutator_desc(mut), Color("e0503a"))
		t.custom_minimum_size = Vector2(390, 150)
		row2.add_child(t)
	var best: Dictionary = Weekly.bests().get(d["week"], {})
	var best_text := tr("WEEKLY_NO_BEST") if best.is_empty() else tr("WEEKLY_BEST").format({
		"score": UiKit.thousands(int(best["score"])), "wave": int(best["wave"]),
		"char": tr(CharacterDB.get_character(String(best["char"])).name_key) if String(best.get("char", "")) in CharacterDB.IDS else "?"})
	content.add_child(UiKit.label(best_text, 24, UiKit.GOLD))
	var start := UiKit.button(tr("WEEKLY_START"), 30, Vector2(380, 80), Color("2f8f4e"))
	start.pressed.connect(_start)
	var center := CenterContainer.new()
	center.add_child(start)
	content.add_child(center)
	content.add_child(UiKit.label(tr("WEEKLY_WORLD_TOP"), 26, UiKit.GOLD))
	_board = VBoxContainer.new()
	_board.add_theme_constant_override("separation", 4)
	content.add_child(_board)
	_board_status = UiKit.label("", 20, Color("a8a0b0"))
	content.add_child(_board_status)
	info_label.text = tr("WEEKLY_INFO")
	if not OnlineBoard.enabled():
		_board_status.text = tr("RANK_WORLD_OFF")
		return
	_board_status.text = tr("RANK_LOADING")
	_load_board.call_deferred(String(d["week"]))   # sahne kurulurken kök düğüme HTTPRequest eklenemez


func _load_board(week: String) -> void:
	OnlineBoard.fetch("", func(ok: bool, rows: Array) -> void:
		if not is_inside_tree():
			return
		_board_status.text = "" if ok and not rows.is_empty() else (tr("WEEKLY_WORLD_EMPTY") if ok else tr("RANK_WORLD_ERROR"))
		var me := Leaderboard.player_name()
		var i := 0
		for e: Dictionary in rows:
			i += 1
			if i > 10:
				break
			var cid := String(e.get("char", ""))
			var cname := tr(CharacterDB.get_character(cid).name_key) if cid in CharacterDB.IDS else cid
			var line := "#%d   %s   ·   %s   ·   %s %d   ·   %s" % [i, String(e.get("name", "?")), cname, tr("DAILY_WAVE"), int(e.get("wave", 0)), UiKit.thousands(int(e.get("score", 0)))]
			var col := Color("ffd84a") if String(e.get("name", "")) == me else (Color("ffe08a") if i <= 3 else Color("e8e0f0"))
			_board.add_child(UiKit.label(line, 21, col)), week)


static func _left_text(sec: int) -> String:
	var days := sec / 86400
	var hours := (sec % 86400) / 3600
	if days > 0:
		return TranslationServer.translate("WEEKLY_LEFT_DH").format({"d": days, "h": hours})
	return TranslationServer.translate("WEEKLY_LEFT_H").format({"h": maxi(hours, 1)})


func _tile(head: String, name_text: String, desc: String, col: Color) -> Control:
	var p := card(col)
	p.custom_minimum_size = Vector2(390, 100)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	box.add_child(UiKit.label(head, 18, col.lightened(0.3)))
	var l := UiKit.label(name_text, 26)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	if desc != "":
		var dl := UiKit.label(desc, 19, Color("d8d0e0"))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(dl)
	return p


func _start() -> void:
	Weekly.pending = true
	SceneRouter.go_to(GameConst.SCENE_CHARACTER_SELECT)
