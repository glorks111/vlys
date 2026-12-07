extends MetaScreen
## Günlük meydan okuma: bugünün sabit kurgusu, yerel skor tablosu (son 14 gün), Başla.


func _ready() -> void:
	build(tr("DAILY_TITLE"))
	_quests()
	var d := MetaProgress.daily_setup()
	var c := CharacterDB.get_character(d["character"])
	var m := MapDB.get_map(d["map"])
	var w := WeaponDB.get_weapon(d["weapon"], 1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	row.add_child(_tile(tr("DAILY_CHARACTER"), tr(c.name_key), UiKit.icon_box(UiKit.character_icon(c, 1.4), Vector2(0, 120), Vector2(0, 22)), c.color))
	row.add_child(_tile(tr("DAILY_WEAPON"), tr(w.name_key) if w else d["weapon"], UiKit.icon_box(UiKit.weapon_icon(w, 1.6), Vector2(0, 120), UiKit.weapon_offset(w)) if w else Control.new(), Color("ffcf4a")))
	row.add_child(_tile(tr("DAILY_MAP"), tr(m.name_key), _swatch(m), m.accent))
	var danger := RunState.get_config().get_danger(int(d["danger"]))
	row.add_child(_tile(tr("DAILY_DANGER"), tr(danger.name_key), UiKit.label(str(d["danger"]), 64, danger.color), danger.color))
	var start := UiKit.button(tr("DAILY_START"), 30, Vector2(360, 80), Color("2f8f4e"))
	start.pressed.connect(_start)
	var center := CenterContainer.new()
	center.add_child(start)
	content.add_child(center)
	content.add_child(UiKit.label(tr("DAILY_BOARD"), 26, UiKit.GOLD))
	var scores := MetaProgress.daily_scores()
	var keys := scores.keys()
	keys.sort()
	keys.reverse()
	if keys.is_empty():
		content.add_child(UiKit.label(tr("DAILY_EMPTY"), 20, Color("a8a0b0")))
	for k in keys:
		var s: Dictionary = scores[k]
		var line := "%s   %s %d   ·   %s %d   ·   %s %d" % [k, tr("DAILY_SCORE"), int(s["score"]), tr("DAILY_WAVE"), int(s["wave"]), tr("DAILY_KILLS"), int(s["kills"])]
		content.add_child(UiKit.label(line, 20, Color("ffd84a") if k == d["date"] else Color("e8e0f0")))
	info_label.text = tr("DAILY_INFO")


## Günlük görevler (üstte): 3 görev, ilerleme çubuğu, ödül
func _quests() -> void:
	var head := HBoxContainer.new()
	content.add_child(head)
	var t := UiKit.label(tr("QUEST_TITLE") + "  (%d/3)" % Quests.done_count(), 28, UiKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var now := Time.get_datetime_dict_from_system()
	head.add_child(UiKit.label(tr("QUEST_RESET").format({"h": maxi(24 - int(now["hour"]), 1)}), 20, Color("a8a0b0"), HORIZONTAL_ALIGNMENT_RIGHT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	for q: Dictionary in Quests.current():
		var done: bool = q["done"]
		var col := Color("4fc06a") if done else Color("e0a040")
		var p := card(col)
		p.custom_minimum_size = Vector2(395, 120)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		p.add_child(box)
		var l := UiKit.label(Quests.text(q), 21, Color.WHITE if not done else Color("bfe8c8"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
		var bar := ProgressBar.new()
		bar.max_value = float(q["target"])
		bar.value = float(q["progress"])
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		box.add_child(bar)
		box.add_child(UiKit.label("%d / %d   ·   %s" % [int(q["progress"]), int(q["target"]), tr("QUEST_REWARD").format({"n": int(q["reward"])})], 18, col.lightened(0.3)))
		row.add_child(p)


func _tile(head: String, name_text: String, icon: Control, col: Color) -> Control:
	var p := card(col)
	p.custom_minimum_size = Vector2(270, 230)
	var box := VBoxContainer.new()
	p.add_child(box)
	box.add_child(UiKit.label(head, 18, col.lightened(0.3)))
	icon.custom_minimum_size.y = maxf(icon.custom_minimum_size.y, 120)
	box.add_child(icon)
	var l := UiKit.label(name_text, 24)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return p


func _swatch(m: MapTheme) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 120)
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2(40, 10), Vector2(c.size.x - 80, 100))
		c.draw_rect(r, m.ground_a)
		c.draw_rect(Rect2(r.position + Vector2(10, 40), Vector2(r.size.x - 20, 14)), m.ground_b)
		c.draw_rect(r, m.accent, false, 3.0))
	return c


func _start() -> void:
	MetaProgress.start_daily_run()
	SceneRouter.go_to(GameConst.SCENE_GAME)
