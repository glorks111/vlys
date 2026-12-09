extends MetaScreen
## ELMAS MARKETİ (eski Sığınak): üç sekme
##  - GELİŞTİRMELER: kalıcı yapılar (her run'a bonus)
##  - KARAKTERLER: kilitli hayatta kalanları elmasla hemen aç (ya da koşulunu tamamla)
##  - TAKVİYELER: tek kullanımlık; sonraki run'da kendiliğinden kullanılır
## Test: --shelter-test (elmas ver, her yapıyı bir kez geliştir), --market-tab=N

const TABS := ["MARKET_TAB_UPGRADES", "MARKET_TAB_CHARACTERS", "MARKET_TAB_BOOSTS"]
const ICONS := {"workshop": "⚒", "infirmary": "✚", "armory": "▤", "garden": "❀", "training": "⚔", "scavenger": "⚙", "lookout": "◉"}

var _tab := 0
var _tab_row: HBoxContainer
var _body: Control


func _ready() -> void:
	build(tr("MARKET_TITLE"))
	_tab_row = HBoxContainer.new()
	_tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_row.add_theme_constant_override("separation", 12)
	content.add_child(_tab_row)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	_body = CenterContainer.new()
	center.add_child(_body)
	var args := GameArgs.user()
	if "--shelter-test" in args:   # CI: elmas ver, her yapıyı bir kez geliştir
		SaveManager.add_gems(400)
		for id in MetaProgress.BUILDINGS:
			MetaProgress.upgrade_building(id)
	for a in args:
		if a.begins_with("--market-tab="):
			_tab = clampi(int(a.get_slice("=", 1)), 0, TABS.size() - 1)
	_rebuild()


func _rebuild() -> void:
	for c in _tab_row.get_children():
		c.queue_free()
	for i in TABS.size():
		var b := UiKit.button(tr(TABS[i]), 24, Vector2(260, 58), Color("b8781e") if i == _tab else Color("5a4570"))
		b.pressed.connect(func() -> void:
			UiSound.click()
			_tab = i
			_rebuild())
		_tab_row.add_child(b)
	for c in _body.get_children():
		c.queue_free()
	match _tab:
		0: _body.add_child(_upgrades())
		1: _body.add_child(_characters())
		2: _body.add_child(_boosts())
	info_label.text = tr(["SHELTER_INFO", "MARKET_CHAR_INFO", "MARKET_BOOST_INFO"][_tab])
	refresh_gems()


func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	return g


# ---------------- Geliştirmeler ----------------

func _upgrades() -> Control:
	var g := _grid(4)
	for id in MetaProgress.BUILDINGS:
		g.add_child(_building(id))
	return g


func _building(id: String) -> Control:
	var lv := MetaProgress.building_level(id)
	var mx := int(MetaProgress.BUILDINGS[id]["max"])
	var cost := MetaProgress.building_cost(id)
	var col := Color("ffd84a") if lv >= mx else (Color("8fe03a") if lv > 0 else Color("8a7a90"))
	var p := card(col)
	p.custom_minimum_size = Vector2(290, 250)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label(String(ICONS.get(id, "■")), 30, col))
	var name_l := UiKit.label(tr("SHELTER_" + id.to_upper()), 24, col.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_l)
	box.add_child(head)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.show_percentage = false
	bar.max_value = mx
	bar.value = lv
	box.add_child(bar)
	box.add_child(UiKit.label(tr("SHELTER_LEVEL").format({"n": lv, "m": mx}), 17, col))
	var desc := UiKit.label(tr("SHELTER_" + id.to_upper() + "_DESC"), 17, Color("e8e0f0"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	var b := UiKit.button(tr("SHELTER_MAXED") if cost < 0 else tr("SHELTER_BUILD").format({"c": cost}), 20, Vector2(0, 52), Color("2f6f8f"))
	b.disabled = cost < 0 or MetaProgress.gems() < cost
	b.pressed.connect(func() -> void:
		if MetaProgress.upgrade_building(id):
			Sfx.play(&"buy")
			_rebuild())
	box.add_child(b)
	return p


# ---------------- Karakterler ----------------

func _characters() -> Control:
	var g := _grid(5)
	var any := false
	for id: String in CharacterDB.IDS:
		var c := CharacterDB.get_character(id)
		if c.unlocked_by_default:
			continue
		any = true
		g.add_child(_char_card(c))
	if not any:
		return UiKit.label(tr("MARKET_ALL_OWNED"), 26, UiKit.GOLD)
	return g


func _char_card(c: CharacterData) -> Control:
	var owned := CharacterDB.is_unlocked(c)
	var col := Color("8fe03a") if owned else c.color
	var p := card(col)
	p.custom_minimum_size = Vector2(232, 300)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	var art := UiKit.icon_box(UiKit.character_icon(c, 1.2), Vector2(0, 118), Vector2(0, -6))
	if not owned:
		art.modulate = Color(0.35, 0.35, 0.4)
	box.add_child(art)
	box.add_child(UiKit.label(tr(c.name_key), 22, col.lightened(0.3)))
	if owned:
		box.add_child(UiKit.label(tr("MARKET_OWNED"), 18, Color("8fe03a")))
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(sp)
		return p
	var cond := UiKit.label(CharacterDB.unlock_text(c), 15, Color("d8d0e0"))
	cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cond.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(cond)
	var prog := c.unlock_progress(SaveManager.meta)
	if prog.y > 0:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 10)
		bar.show_percentage = false
		bar.max_value = prog.y
		bar.value = mini(prog.x, prog.y)
		box.add_child(bar)
		box.add_child(UiKit.label("%s / %s" % [UiKit.thousands(mini(prog.x, prog.y)), UiKit.thousands(prog.y)], 14, Color("b8b0c0")))
	var b := UiKit.button(tr("MARKET_BUY").format({"c": c.gem_cost}), 20, Vector2(0, 50), Color("2f6f8f"))
	b.disabled = c.gem_cost <= 0 or MetaProgress.gems() < c.gem_cost
	b.pressed.connect(func() -> void:
		if CharacterDB.buy(c):
			Sfx.play(&"level_up")
			Achievements.toast(tr("CHAR_UNLOCKED").format({"name": tr(c.name_key)}), tr("MARKET_OWNED"))
			_rebuild())
	box.add_child(b)
	return p


# ---------------- Takviyeler ----------------

func _boosts() -> Control:
	var g := _grid(3)
	for id: String in MetaProgress.BOOSTS:
		g.add_child(_boost_card(id))
	return g


func _boost_card(id: String) -> Control:
	var n := MetaProgress.boost_count(id)
	var cost := int(MetaProgress.BOOSTS[id])
	var col := Color("7ad8ff")
	var p := card(col)
	p.custom_minimum_size = Vector2(330, 280)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	box.add_child(UiKit.label(tr("BOOST_" + id.to_upper()), 26, col.lightened(0.2)))
	box.add_child(UiKit.label(tr("MARKET_HAVE").format({"n": n}), 18, Color("8fe03a") if n > 0 else Color("a8a0b0")))
	var desc := UiKit.label(tr("BOOST_" + id.to_upper() + "_DESC"), 18, Color("e8e0f0"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	var b := UiKit.button(tr("MARKET_BUY").format({"c": cost}), 22, Vector2(0, 56), Color("2f6f8f"))
	b.disabled = MetaProgress.gems() < cost
	b.pressed.connect(func() -> void:
		if MetaProgress.buy_boost(id):
			Sfx.play(&"buy")
			_rebuild())
	box.add_child(b)
	return p
