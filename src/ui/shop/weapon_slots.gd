class_name WeaponSlots
extends HBoxContainer
## Sahip olunan silahlar: slot kutuları + seçilen silahın TÜM özellikleri + Sat / Birleştir.
## Mağaza, Boss Sandığı ve duraklatma menüsünde ortak. Satış/birleştirme kapatılabilir (duraklatmada yalnızca bakılır).

signal changed   ## satış / birleştirme sonrası (üst ekran tekliflerini tazeler)
signal selection_changed

var allow_actions := true
var slot_size := Vector2(104, 92)
var hint_text := ""

var selected: int = -1
var _title: Label
var _box: HBoxContainer
var _name: Label
var _info: Label
var _sell: Button
var _merge: Button


func _init(actions := true, slot := Vector2(104, 92)) -> void:
	allow_actions = actions
	slot_size = slot
	add_theme_constant_override("separation", 12)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	add_child(left)
	_title = UiKit.label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	left.add_child(_title)
	_box = HBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	left.add_child(_box)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size.x = 380
	right.add_theme_constant_override("separation", 2)
	add_child(right)
	_name = UiKit.label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_name)
	_info = UiKit.label("", 16, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_LEFT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_info)
	var actions_row := HBoxContainer.new()
	actions_row.add_theme_constant_override("separation", 10)
	right.add_child(actions_row)
	_sell = UiKit.button("", 20, Vector2(160, 46), Color("8e3b3b"))
	_sell.pressed.connect(_on_sell)
	actions_row.add_child(_sell)
	_merge = UiKit.button("", 20, Vector2(160, 46), Color("4b3aa8"))
	_merge.pressed.connect(_on_merge)
	actions_row.add_child(_merge)


## Seçilen silahın özellik metni (tek paragraf, " · " ile)
static func stats_text(w: Dictionary) -> String:
	var data := Evolution.data_for(w)
	if data == null:
		return ""
	return "  ·  ".join(UiKit.weapon_desc(data).split("\n"))


static func title_of(w: Dictionary) -> String:
	var data := Evolution.data_for(w)
	if data == null:
		return str(w.get("family", "?"))
	var t := TranslationServer.translate(data.name_key)
	return t if data.evolved else "%s %s" % [t, GameConst.TIER_NUMERALS[data.tier - 1]]


func refresh() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	if selected >= RunState.weapons.size():
		selected = -1
	_title.text = tr("SHOP_YOUR_WEAPONS").format({"n": RunState.weapons.size(), "m": RunState.max_weapon_slots()})
	for i in RunState.max_weapon_slots():
		if i < RunState.weapons.size():
			_box.add_child(_slot(i))
		else:
			var empty := Panel.new()
			empty.custom_minimum_size = slot_size
			empty.add_theme_stylebox_override("panel", UiKit.card_style(Color("4a4250"), 0.0, 3, Color("2a2133")))
			_box.add_child(empty)
	if selected >= 0:
		var w: Dictionary = RunState.weapons[selected]
		var data := Evolution.data_for(w)
		_name.text = title_of(w)
		_name.add_theme_color_override("font_color", data.get_tier_color().lightened(0.35))
		var txt := stats_text(w)
		var fam := str(w["family"])
		if not data.evolved and data.tier >= GameConst.MAX_TIER and Evolution.has_recipe(fam):   # evrim ipucu
			txt += "\n" + (tr("EVO_HINT_KNOWN").format({"item": Evolution.item_name(fam)}) if Evolution.is_known(fam) else tr("EVO_HINT_UNKNOWN"))
		var sets := Synergy.sets_for_weapon(fam)
		for id in sets:
			txt += "  [%s %d/%d]" % [tr(Synergy.name_key(id)), Synergy.count(id), Synergy.NEED]
		_info.text = txt
		_sell.visible = allow_actions
		_merge.visible = allow_actions
		_sell.text = tr("SHOP_SELL").format({"c": ShopLogic.sell_price(selected)})
		_sell.disabled = RunState.weapons.size() <= 1
		_merge.text = tr("SHOP_MERGE")
		_merge.disabled = RunState.find_merge_partner(selected) == -1
	else:
		_name.text = ""
		_info.text = hint_text if hint_text != "" else (tr("SHOP_HINT") if allow_actions else tr("WEAPON_TAP_INFO"))
		_sell.visible = false
		_merge.visible = false


func _slot(i: int) -> Control:
	var w: Dictionary = RunState.weapons[i]
	var data := Evolution.data_for(w)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = slot_size
	var col := data.get_tier_color()
	var sel := i == selected
	b.add_theme_stylebox_override("normal", UiKit.card_style(Color.WHITE if sel else col, 0.2 if sel else 0.0, 5 if sel else 4))
	b.add_theme_stylebox_override("hover", UiKit.card_style(Color.WHITE if sel else col, 0.12, 5 if sel else 4))
	b.add_theme_stylebox_override("pressed", UiKit.card_style(Color.WHITE, 0.2, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon := UiKit.icon_box(UiKit.weapon_icon(data, 0.95 * slot_size.x / 104.0), slot_size, UiKit.weapon_offset(data))
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	var tl := UiKit.label("EVO" if data.evolved else GameConst.TIER_NUMERALS[data.tier - 1], 18, col.lightened(0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	tl.position = Vector2(slot_size.x - 34, 2)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tl)
	b.pressed.connect(func() -> void:
		selected = -1 if selected == i else i
		refresh()
		selection_changed.emit())
	return b


func _on_sell() -> void:
	if ShopLogic.sell(selected):
		Sfx.play(&"buy", -3.0, 0.7)
		selected = -1
		RunState.save_to_disk()
		refresh()
		changed.emit()


func _on_merge() -> void:
	if selected < 0:
		return
	var partner := RunState.find_merge_partner(selected)
	if partner != -1:
		RunState.merge_weapons(mini(selected, partner), maxi(selected, partner))
		selected = -1
		Settings.vibrate(30)
		Sfx.play(&"level_up", 0.0, 1.25)
		RunState.save_to_disk()
		refresh()
		changed.emit()
