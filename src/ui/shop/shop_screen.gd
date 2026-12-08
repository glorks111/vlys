class_name ShopScreen
extends Control
## Dalga arası mağaza: 4 teklif (silah / eşya), satın al, kilitle, yenile.
## Alt kısımda sahip olunan silahlar (WeaponSlots): dokun -> tüm özellikler, sat veya aynısıyla birleştir.
## Arayüz koddan kurulur (UiKit); kurallar ShopLogic'te.

signal closed

const CARD_SIZE := Vector2(272, 316)

var _offers: Array = []

var _title: Label
var _materials: Label
var _reroll: Button
var _ad_reroll: Button
var _go: Button
var _cards: HBoxContainer
var _slots: WeaponSlots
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
	root.add_theme_constant_override("separation", 6)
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
	_ad_reroll = UiKit.button("", 20, Vector2(190, 64), Color("2a6f9a"))   # ödüllü reklam: ücretsiz yenile
	_ad_reroll.pressed.connect(_on_ad_reroll)
	top.add_child(_ad_reroll)
	_go = UiKit.button("", 26, Vector2(280, 64), Color("2f8f4e"))
	_go.pressed.connect(_on_go)
	top.add_child(_go)

	# --- Teklifler ---
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 16)
	_cards.custom_minimum_size = Vector2(0, CARD_SIZE.y)
	root.add_child(_cards)

	# --- Silahlar (seçilen silahın tüm özellikleri + sat / birleştir) ---
	_slots = WeaponSlots.new(true, Vector2(96, 84))
	_slots.changed.connect(_refresh_all)
	root.add_child(_slots)

	_items_label = UiKit.label("", 17, Color("e8e0f0"), HORIZONTAL_ALIGNMENT_LEFT)
	_items_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_items_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_items_label)


# ---------------- Akış ----------------

func open() -> void:
	if RunState.shop_wave != RunState.wave or RunState.shop_offers.is_empty():
		RunState.shop_offers = ShopLogic.refill(RunState.shop_offers)
		RunState.shop_wave = RunState.wave
	_offers = RunState.shop_offers
	_slots.selected = 0 if GameArgs.has("--select-slot") else -1   # CI: seçili silah özellikleri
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


func _on_ad_reroll() -> void:
	_ad_reroll.disabled = true
	if await Ads.rewarded("shop_reroll"):
		RunState.ad_reroll_wave = RunState.wave
		_offers = ShopLogic.refill(_offers)
		RunState.shop_offers = _offers
		Sfx.play(&"buy", -3.0, 0.8)
		RunState.save_to_disk()
	_ad_reroll.disabled = false
	_refresh_all()


func _on_buy(offer: Dictionary) -> void:
	if not ShopLogic.buy(offer):
		Sfx.play(&"deny")
		return
	Sfx.play(&"buy")
	_offers.erase(offer)
	RunState.shop_offers = _offers
	_slots.selected = -1
	Settings.vibrate(25)
	RunState.save_to_disk()
	_refresh_all()


func _on_lock(offer: Dictionary) -> void:
	offer["locked"] = not offer.get("locked", false)
	_refresh_cards()


# ---------------- Görünüm ----------------

func _refresh_all() -> void:
	_refresh_top()
	_refresh_cards()
	_slots.refresh()
	_refresh_items()


func _refresh_top() -> void:
	_title.text = tr("SHOP_TITLE").format({"n": RunState.wave})
	_materials.text = tr("HUD_MATERIALS").format({"n": RunState.materials})
	var cost := ShopLogic.reroll_cost()
	_reroll.text = tr("SHOP_REROLL").format({"c": cost})
	_reroll.disabled = RunState.materials < cost
	_ad_reroll.text = tr("AD_FREE_REROLL")
	_ad_reroll.visible = Ads.rewarded_ready("shop_reroll") and RunState.ad_reroll_wave != RunState.wave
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


## 5+ teklifte kartlar ekrana sığacak kadar daralır (taşma olmasın)
func _card_width() -> float:
	var n := maxi(_offers.size(), 1)
	var avail := get_viewport_rect().size.x - 70.0
	return clampf((avail - 16.0 * (n - 1)) / n, 200.0, CARD_SIZE.x)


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
	panel.custom_minimum_size = Vector2(_card_width(), CARD_SIZE.y)
	panel.add_theme_stylebox_override("panel", UiKit.card_style(border, 0.08 if offer.get("locked", false) else 0.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(UiKit.label(head, 17, border.lightened(0.3)))
	var name_label := UiKit.label(name_text, 26)
	name_label.clip_text = true
	box.add_child(name_label)
	box.add_child(icon)
	var desc_label := UiKit.label(desc, 16, Color("e8e0f0"))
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
			Vector2(84 if _card_width() > 250.0 else 64, 56), Color("b0802a") if offer.get("locked", false) else Color("5a4570"))
	lock.pressed.connect(_on_lock.bind(offer))
	row.add_child(lock)
	return panel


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
