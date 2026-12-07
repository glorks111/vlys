class_name ShopScreen
extends Control
## Dalga arası mağaza: 4 teklif (silah / eşya), satın al, kilitle, yenile.
## Alt kısımda sahip olunan silahlar: seçip sat veya aynısıyla birleştir.
## Arayüz koddan kurulur (UiKit); kurallar ShopLogic'te.

signal closed

const CARD_SIZE := Vector2(272, 330)

var _offers: Array = []
var _selected_weapon: int = -1

var _title: Label
var _materials: Label
var _reroll: Button
var _go: Button
var _cards: HBoxContainer
var _weapons_title: Label
var _weapons_box: HBoxContainer
var _info: Label
var _sell: Button
var _merge: Button
var _items_label: Label


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Events.materials_changed.connect(_on_materials_changed)


func _on_materials_changed(_n: int) -> void:
	if visible:
		_refresh_top()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.105, 0.078, 0.149, 0.96)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin := SafeAreaMargin.new()
	margin.extra_margin = 4
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	margin.add_child(pad)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	pad.add_child(root)

	# --- Üst çubuk ---
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	root.add_child(top)
	_title = UiKit.label("", 38, UiKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_materials = UiKit.label("", 30, Color("9bf06b"))
	top.add_child(_materials)
	_reroll = UiKit.button("", 24, Vector2(230, 64))
	_reroll.pressed.connect(_on_reroll)
	top.add_child(_reroll)
	_go = UiKit.button("", 26, Vector2(280, 64), Color("2f8f4e"))
	_go.pressed.connect(_on_go)
	top.add_child(_go)

	# --- Teklifler ---
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 16)
	_cards.custom_minimum_size = Vector2(0, CARD_SIZE.y)
	root.add_child(_cards)

	# --- Silahlar ---
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	bottom.add_child(left)
	_weapons_title = UiKit.label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	left.add_child(_weapons_title)
	_weapons_box = HBoxContainer.new()
	_weapons_box.add_theme_constant_override("separation", 8)
	left.add_child(_weapons_box)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	bottom.add_child(right)
	_info = UiKit.label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_info)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	right.add_child(actions)
	_sell = UiKit.button("", 22, Vector2(170, 56), Color("8e3b3b"))
	_sell.pressed.connect(_on_sell)
	actions.add_child(_sell)
	_merge = UiKit.button("", 22, Vector2(170, 56), Color("4b3aa8"))
	_merge.pressed.connect(_on_merge)
	actions.add_child(_merge)

	_items_label = UiKit.label("", 19, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_LEFT)
	_items_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_items_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_items_label)


# ---------------- Akış ----------------

func open() -> void:
	if RunState.shop_wave != RunState.wave or RunState.shop_offers.is_empty():
		RunState.shop_offers = ShopLogic.refill(RunState.shop_offers)
		RunState.shop_wave = RunState.wave
	_offers = RunState.shop_offers
	_selected_weapon = -1
	visible = true
	TutorialHint.show_once(self, "shop", tr("HINT_SHOP"), true)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	RunState.save_to_disk()
	_refresh_all()


func _on_go() -> void:
	RunState.shop_offers = _offers
	RunState.save_to_disk()
	visible = false
	closed.emit()


func _on_reroll() -> void:
	var cost := ShopLogic.reroll_cost()
	if not RunState.spend_materials(cost):
		Sfx.play(&"deny")
		return
	Sfx.play(&"buy", -3.0, 0.8)
	RunState.reroll_count += 1
	_offers = ShopLogic.refill(_offers)
	RunState.shop_offers = _offers
	Settings.vibrate(15)
	_refresh_all()


func _on_buy(offer: Dictionary) -> void:
	if not ShopLogic.buy(offer):
		Sfx.play(&"deny")
		return
	Sfx.play(&"buy")
	_offers.erase(offer)
	RunState.shop_offers = _offers
	_selected_weapon = -1
	Settings.vibrate(25)
	RunState.save_to_disk()
	_refresh_all()


func _on_lock(offer: Dictionary) -> void:
	offer["locked"] = not offer.get("locked", false)
	_refresh_cards()


func _on_select_weapon(index: int) -> void:
	_selected_weapon = -1 if _selected_weapon == index else index
	_refresh_weapons()


func _on_sell() -> void:
	if ShopLogic.sell(_selected_weapon):
		_selected_weapon = -1
		_refresh_all()


func _on_merge() -> void:
	if _selected_weapon < 0:
		return
	var partner := RunState.find_merge_partner(_selected_weapon)
	if partner != -1:
		var keep := mini(_selected_weapon, partner)
		RunState.merge_weapons(keep, maxi(_selected_weapon, partner))
		_selected_weapon = -1
		Settings.vibrate(30)
		Sfx.play(&"level_up", 0.0, 1.25)
		_refresh_all()


# ---------------- Görünüm ----------------

func _refresh_all() -> void:
	_refresh_top()
	_refresh_cards()
	_refresh_weapons()
	_refresh_items()


func _refresh_top() -> void:
	_title.text = tr("SHOP_TITLE").format({"n": RunState.wave})
	_materials.text = tr("HUD_MATERIALS").format({"n": RunState.materials})
	var cost := ShopLogic.reroll_cost()
	_reroll.text = tr("SHOP_REROLL").format({"c": cost})
	_reroll.disabled = RunState.materials < cost
	_go.text = tr("SHOP_GO").format({"n": RunState.wave})


func _refresh_cards() -> void:
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	for offer in _offers:
		_cards.add_child(_make_card(offer))
	if _offers.is_empty():
		_cards.add_child(UiKit.label(tr("SHOP_EMPTY"), 28, Color(1, 1, 1, 0.6)))
	# Para değişince satın al butonlarını tazelemek için üst çubuk da güncellenir
	_refresh_top()


## "Set: Kundakçı 2/3" satırları
func _synergy_text(sets: Array[String]) -> String:
	var out := ""
	for id in sets:
		out += "\n[%s %d/%d]" % [tr(Synergy.name_key(id)), Synergy.count(id), Synergy.NEED]
	return out


func _make_card(offer: Dictionary) -> Control:
	var is_weapon: bool = offer["type"] == "weapon"
	var border: Color
	var head: String
	var name_text: String
	var desc: String
	var icon: Control
	var can_buy := RunState.materials >= int(offer["price"])
	if is_weapon:
		var data := WeaponDB.get_weapon(offer["family"], int(offer["tier"]))
		border = data.get_tier_color()
		head = "%s · %s %s" % [tr("SHOP_WEAPON"), tr("SHOP_TIER"), GameConst.TIER_NUMERALS[data.tier - 1]]
		name_text = tr(data.name_key)
		desc = UiKit.weapon_desc(data)
		icon = UiKit.icon_box(UiKit.weapon_icon(data, 1.5), Vector2(0, 76), UiKit.weapon_offset(data))
		desc += _synergy_text(Synergy.sets_for_weapon(String(offer["family"])))
		if not ShopLogic.can_take_weapon(offer["family"], int(offer["tier"])):
			can_buy = false
			desc += "\n" + tr("SHOP_NO_SLOT")
	else:
		var item := ItemDB.get_item(offer["id"])
		border = GameConst.RARITY_COLORS[int(item.rarity)]
		head = "%s · %s" % [tr("SHOP_ITEM"), tr(GameConst.RARITY_KEYS[int(item.rarity)])]
		name_text = tr(item.name_key)
		desc = ItemDB.describe(item)
		if "cursed" in item.tags:
			border = Color("9a3aff")
			head = "%s · %s" % [tr("SHOP_ITEM"), tr("RARITY_CURSED")]
		desc += _synergy_text(Synergy.sets_for_item(String(item.id)))
		var owned := int(RunState.items.get(String(item.id), 0))
		if owned > 0:
			desc += "\n" + tr("SHOP_OWNED").format({"n": owned})
		icon = UiKit.icon_box(UiKit.item_icon(item, 1.0), Vector2(0, 76))

	var panel := PanelContainer.new()
	panel.custom_minimum_size = CARD_SIZE
	panel.add_theme_stylebox_override("panel", UiKit.card_style(border, 0.08 if offer.get("locked", false) else 0.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(UiKit.label(head, 17, border.lightened(0.3)))
	var name_label := UiKit.label(name_text, 26)
	name_label.clip_text = true
	box.add_child(name_label)
	box.add_child(icon)
	var desc_label := UiKit.label(desc, 18, Color("e8e0f0"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var buy := UiKit.button(tr("SHOP_BUY").format({"c": int(offer["price"])}), 22, Vector2(0, 56), Color("2f8f4e"))
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy.disabled = not can_buy
	buy.pressed.connect(_on_buy.bind(offer))
	row.add_child(buy)
	var lock := UiKit.button(tr("SHOP_LOCKED") if offer.get("locked", false) else tr("SHOP_LOCK"), 18,
			Vector2(84, 56), Color("b0802a") if offer.get("locked", false) else Color("5a4570"))
	lock.pressed.connect(_on_lock.bind(offer))
	row.add_child(lock)
	return panel


func _refresh_weapons() -> void:
	for c in _weapons_box.get_children():
		_weapons_box.remove_child(c)
		c.queue_free()
	_weapons_title.text = tr("SHOP_YOUR_WEAPONS").format({"n": RunState.weapons.size(), "m": RunState.max_weapon_slots()})
	for i in RunState.max_weapon_slots():
		if i < RunState.weapons.size():
			var w: Dictionary = RunState.weapons[i]
			var data := Evolution.data_for(w)
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(104, 92)
			var col := data.get_tier_color()
			var sel := i == _selected_weapon
			b.add_theme_stylebox_override("normal", UiKit.card_style(Color.WHITE if sel else col, 0.2 if sel else 0.0, 5 if sel else 4))
			b.add_theme_stylebox_override("hover", UiKit.card_style(Color.WHITE if sel else col, 0.12, 5 if sel else 4))
			b.add_theme_stylebox_override("pressed", UiKit.card_style(Color.WHITE, 0.2, 5))
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			var icon := UiKit.icon_box(UiKit.weapon_icon(data, 0.95), Vector2(104, 92), UiKit.weapon_offset(data))
			icon.set_anchors_preset(Control.PRESET_FULL_RECT)
			b.add_child(icon)
			var tl := UiKit.label("EVO" if data.evolved else GameConst.TIER_NUMERALS[data.tier - 1], 18, col.lightened(0.3), HORIZONTAL_ALIGNMENT_RIGHT)
			tl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			tl.position = Vector2(70, 2)
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tl)
			b.pressed.connect(_on_select_weapon.bind(i))
			_weapons_box.add_child(b)
		else:
			var empty := Panel.new()
			empty.custom_minimum_size = Vector2(104, 92)
			empty.add_theme_stylebox_override("panel", UiKit.card_style(Color("4a4250"), 0.0, 3, Color("2a2133")))
			_weapons_box.add_child(empty)

	if _selected_weapon >= 0 and _selected_weapon < RunState.weapons.size():
		var w: Dictionary = RunState.weapons[_selected_weapon]
		var data := Evolution.data_for(w)
		_info.text = tr(data.name_key) if data.evolved else "%s %s" % [tr(data.name_key), GameConst.TIER_NUMERALS[data.tier - 1]]
		var fam := str(w["family"])
		if not data.evolved and data.tier >= GameConst.MAX_TIER and Evolution.has_recipe(fam):   # evrim ipucu
			_info.text += "  ·  " + (tr("EVO_HINT_KNOWN").format({"item": Evolution.item_name(fam)}) if Evolution.is_known(fam) else tr("EVO_HINT_UNKNOWN"))
		_sell.visible = true
		_merge.visible = true
		_sell.text = tr("SHOP_SELL").format({"c": ShopLogic.sell_price(_selected_weapon)})
		_sell.disabled = RunState.weapons.size() <= 1
		_merge.text = tr("SHOP_MERGE")
		_merge.disabled = RunState.find_merge_partner(_selected_weapon) == -1
	else:
		_info.text = tr("SHOP_HINT")
		_sell.visible = false
		_merge.visible = false


func _refresh_items() -> void:
	if RunState.items.is_empty():
		_items_label.text = tr("SHOP_ITEMS").format({"list": "-"})
		return
	var parts: PackedStringArray = []
	for id in RunState.items:
		var it := ItemDB.get_item(str(id))
		if it:
			var n := int(RunState.items[id])
			parts.append(tr(it.name_key) + (" x%d" % n if n > 1 else ""))
	_items_label.text = tr("SHOP_ITEMS").format({"list": ", ".join(parts)})
