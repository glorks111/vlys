extends MetaScreen
## Zombi kod defteri: her tür için öldürme sayısı. 25'te kart açılır (bilgi), 250'de ustalık (+%1 kalıcı hasar).


func _ready() -> void:
	build(tr("CODEX_TITLE"))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(grid)
	content.add_child(center)
	for id in MetaProgress.CODEX_IDS:
		grid.add_child(_card(id))
	_evolutions()
	info_label.text = tr("CODEX_INFO").format({"n": MetaProgress.codex_mastered(), "pct": int(MetaProgress.codex_damage_pct())})


## Silah evrimleri: bulunan tarifler açık, diğerleri "Silah IV + ???"
func _evolutions() -> void:
	content.add_child(UiKit.label(tr("EVO_CODEX_TITLE").format({"n": Evolution.known_count(), "m": Evolution.RECIPES.size()}), 30, UiKit.GOLD))
	var hint := UiKit.label(tr("EVO_CODEX_HINT"), 19, Color("d8d0e0"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(grid)
	content.add_child(center)
	var fams: Array = Evolution.RECIPES.keys()
	fams.sort_custom(func(a: String, b: String) -> bool: return int(Evolution.is_known(a)) > int(Evolution.is_known(b)))
	for f: String in fams:
		var known := Evolution.is_known(f) or Achievements.unlock_all_for_test()
		var col := Evolution.EVO_COLOR if known else Color("5a5260")
		var p := card(col)
		p.custom_minimum_size = Vector2(395, 64)
		var txt := Evolution.recipe_text(f) if known else "%s IV + ???" % WeaponDB.name_of(f)
		var l := UiKit.label(txt, 19, col.lightened(0.25) if known else Color("a8a0b0"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)
		grid.add_child(p)


func _card(id: String) -> Control:
	var data := load("res://data/enemies/%s.tres" % id) as EnemyData
	var kills := MetaProgress.codex_kills(id)
	var found := kills >= MetaProgress.CODEX_DISCOVER or Achievements.unlock_all_for_test()
	var master := kills >= MetaProgress.CODEX_MASTER
	var col := Color("ffd84a") if master else (Color("8fe03a") if found else Color("4a4450"))
	var p := card(col)
	p.custom_minimum_size = Vector2(232, 250)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	p.add_child(box)
	var holder := Node2D.new()
	var v := ZombieVisual.new()
	v.species = data.species
	v.main_color = data.color
	v.radius = clampf(data.radius * 1.5, 24.0, 40.0)
	v.outline_width = 3.5
	holder.add_child(v)
	var icon := UiKit.icon_box(holder, Vector2(0, 100), Vector2(0, 20))
	if not found:
		icon.modulate = Color(0.08, 0.06, 0.1)
	box.add_child(icon)
	box.add_child(UiKit.label(tr(data.name_key) if found else "???", 22, col.lightened(0.2)))
	var desc := UiKit.label(tr("CODEX_" + id.to_upper()) if found else tr("CODEX_LOCKED").format({"n": MetaProgress.CODEX_DISCOVER}), 15, Color("d8d0e0"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.max_value = MetaProgress.CODEX_MASTER
	bar.value = mini(kills, MetaProgress.CODEX_MASTER)
	box.add_child(bar)
	box.add_child(UiKit.label("%d / %d%s" % [kills, MetaProgress.CODEX_MASTER, "  ★ +1%" if master else ""], 15, col))
	return p
