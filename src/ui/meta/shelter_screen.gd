extends MetaScreen
## Sığınak: elmasla kalıcı yapılar kur ve geliştir.

var _row: HBoxContainer


func _ready() -> void:
	build(tr("SHELTER_TITLE"), false)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 14)
	center.add_child(_row)
	if "--shelter-test" in OS.get_cmdline_user_args():   # CI: elmas ver, her yapıyı bir kez geliştir
		SaveManager.add_gems(400)
		for id in MetaProgress.BUILDINGS:
			MetaProgress.upgrade_building(id)
	_rebuild()
	info_label.text = tr("SHELTER_INFO")


func _rebuild() -> void:
	for c in _row.get_children():
		c.queue_free()
	for id in MetaProgress.BUILDINGS:
		_row.add_child(_building(id))
	refresh_gems()


func _building(id: String) -> Control:
	var lv := MetaProgress.building_level(id)
	var mx := int(MetaProgress.BUILDINGS[id]["max"])
	var cost := MetaProgress.building_cost(id)
	var col := Color("ffd84a") if lv >= mx else (Color("8fe03a") if lv > 0 else Color("8a7a90"))
	var p := card(col)
	p.custom_minimum_size = Vector2(285, 400)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	var art := Control.new()
	art.custom_minimum_size = Vector2(0, 130)
	art.draw.connect(_draw_building.bind(art, id, lv))
	box.add_child(art)
	box.add_child(UiKit.label(tr("SHELTER_" + id.to_upper()), 26, col.lightened(0.2)))
	box.add_child(UiKit.label(tr("SHELTER_LEVEL").format({"n": lv, "m": mx}), 18, col))
	var desc := UiKit.label(tr("SHELTER_" + id.to_upper() + "_DESC"), 18, Color("e8e0f0"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	var b := UiKit.button(tr("SHELTER_MAXED") if cost < 0 else tr("SHELTER_BUILD").format({"c": cost}), 22, Vector2(0, 60), Color("2f6f8f"))
	b.disabled = cost < 0 or MetaProgress.gems() < cost
	b.pressed.connect(func() -> void:
		if MetaProgress.upgrade_building(id):
			UiSound.click()
			_rebuild())
	box.add_child(b)
	return p


## Basit yapı çizimleri
func _draw_building(c: Control, id: String, lv: int) -> void:
	var w := c.size.x
	var base := Vector2(w / 2.0, 120)
	var dim := 1.0 if lv > 0 else 0.45
	var wall := Color(0.45, 0.42, 0.4) * dim
	c.draw_rect(Rect2(base + Vector2(-80, -70), Vector2(160, 70)), wall)
	c.draw_colored_polygon(PackedVector2Array([base + Vector2(-92, -70), base + Vector2(0, -110), base + Vector2(92, -70)]), Color(0.45, 0.22, 0.15) * dim)
	c.draw_rect(Rect2(base + Vector2(-16, -40), Vector2(32, 40)), Color(0.2, 0.14, 0.1))
	match id:
		"workshop":
			c.draw_line(base + Vector2(40, -55), base + Vector2(64, -25), Color(0.8, 0.8, 0.85) * dim, 6.0)
			c.draw_circle(base + Vector2(40, -55), 8.0, Color(0.8, 0.8, 0.85) * dim)
		"infirmary":
			c.draw_rect(Rect2(base + Vector2(36, -60), Vector2(12, 32)), Color(0.85, 0.15, 0.15) * dim)
			c.draw_rect(Rect2(base + Vector2(26, -50), Vector2(32, 12)), Color(0.85, 0.15, 0.15) * dim)
		"armory":
			for k in 3:
				c.draw_rect(Rect2(base + Vector2(-70 + k * 14, -30), Vector2(10, 26)), Color(0.55, 0.5, 0.25) * dim)
		"garden":
			for k in 4:
				c.draw_circle(base + Vector2(-60 + k * 40, 6), 10.0, Color(0.3, 0.65, 0.25) * dim)
	for i in lv:
		c.draw_circle(Vector2(20 + i * 22, 14), 7.0, Color("ffd84a"))
