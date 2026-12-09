class_name BossChestScreen
extends Control
## Boss Sandığı: dalga arasında (marketten önce) açılır. 3 yüksek nadirlikte teklif (epik/efsanevi eşya,
## Tier III/IV silah); biri ÜCRETSİZ seçilir. Teklifler ShopLogic.boss_chest_offers'tan gelir.

signal finished

const CARD_SIZE := Vector2(300, 318)

var _offers: Array = []
var _cards: HBoxContainer
var _title: Label
var _sub: Label
var _skip: Button
var _ad_reroll: Button
var _slots: WeaponSlots
var _root: VBoxContainer
var _margin: SafeAreaMargin


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.05, 0.03, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := SafeAreaMargin.new()
	_margin = margin
	margin.extra_margin = 8
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var center := CenterContainer.new()
	margin.add_child(center)
	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 8)
	center.add_child(root)
	_root = root
	root.minimum_size_changed.connect(_fit.call_deferred)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	root.add_child(head)
	_title = UiKit.label("", 40, BossChest.GOLD)
	_title.add_theme_constant_override("outline_size", 10)
	head.add_child(_title)
	_sub = UiKit.label("", 22, Color("f0e0c0"))
	head.add_child(_sub)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 18)
	root.add_child(_cards)
	# Sahip olunan silahlar: özellikleri gör, sat / birleştir; slot doluysa seçili silahın yerine al
	_slots = WeaponSlots.new(true, Vector2(92, 80))
	_slots.changed.connect(_build_cards)
	_slots.selection_changed.connect(_build_cards)
	root.add_child(_slots)
	_skip = UiKit.button("", 20, Vector2(160, 46), Color("5a4570"))
	_skip.pressed.connect(_close)
	_ad_reroll = UiKit.button("", 18, Vector2(200, 46), Color("2a6f9a"))   # ödüllü reklam: teklifleri yenile
	_ad_reroll.pressed.connect(_on_ad_reroll)
	head.add_child(_ad_reroll)
	head.add_child(_skip)   # başlık satırında: uzun kartlarda ekrandan taşmasın


func open() -> void:
	_offers = ShopLogic.boss_chest_offers(RunState.wave)
	_title.text = tr("BOSS_CHEST_TITLE")
	_sub.text = tr("BOSS_CHEST_SUB")
	_skip.text = tr("BOSS_CHEST_SKIP")
	_ad_reroll.text = tr("AD_CHEST_REROLL")
	_ad_reroll.visible = Ads.rewarded_ready("chest_reroll")
	_slots.selected = -1
	_slots.hint_text = ""
	for o in _offers:
		if not ShopLogic.can_take(o):
			_slots.hint_text = tr("BOSS_CHEST_FULL_HINT")
	_build_cards()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	Sfx.play(&"level_up", 0.0, 0.8)
	_fit.call_deferred()
	_watchdog()


## İçerik ekrandan büyükse (çok slot, uzun açıklama) ekrana sığacak kadar küçült
func _fit() -> void:
	if not is_inside_tree():
		return
	var avail := get_viewport_rect().size - Vector2(24, 24)
	var need := _root.get_combined_minimum_size()
	var k := minf(1.0, minf(avail.x / maxf(need.x, 1.0), avail.y / maxf(need.y, 1.0)))
	_root.pivot_offset = need * 0.5
	_root.scale = Vector2(k, k)


## Telefonda bir kez sandık ekranı karartmayla açılıp içerik görünmedi (ekran dışına itilmiş). Açıldıktan
## sonra başlık ekranda değilse güvenli alan sıfırlanır ve yeniden yerleştirilir.
func _watchdog() -> void:
	await get_tree().create_timer(0.6, true, false, true).timeout
	if not visible or not is_inside_tree():
		return
	var screen := get_viewport_rect()
	if screen.encloses(_title.get_global_rect()) and _cards.get_child_count() > 0:
		return
	print("[Vlys] Boss sandığı ekranı: içerik görünmüyor (başlık %s, kart %d) -> yeniden kuruluyor" % [str(_title.get_global_rect()), _cards.get_child_count()])
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_margin.add_theme_constant_override(side, 8)
	if _cards.get_child_count() == 0:
		if _offers.is_empty():
			_offers = ShopLogic.boss_chest_offers(RunState.wave)
		_build_cards()
	_fit()
	modulate.a = 1.0


## Test/bot: alınabilen ilk teklifi seçer
static func auto_pick() -> String:
	for o in ShopLogic.boss_chest_offers(RunState.wave):
		if ShopLogic.can_take(o) and ShopLogic.take_free(o):
			var what: String = o.get("family", o.get("id", "?")) + ("_%d" % int(o["tier"]) if o["type"] == "weapon" else "")
			RunState.boss_chests = maxi(RunState.boss_chests - 1, 0)
			print("[Vlys] Boss sandığı açıldı: %s" % what)
			return what
	RunState.boss_chests = maxi(RunState.boss_chests - 1, 0)
	print("[Vlys] Boss sandığı açıldı: (alınabilecek teklif yok)")
	return ""


func _build_cards() -> void:
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	for o in _offers:
		_cards.add_child(_card(o))
	_slots.refresh()


func _card(offer: Dictionary) -> Control:
	var border: Color
	var head: String
	var name_text: String
	var desc: String
	var icon: Control
	var ok := ShopLogic.can_take(offer)
	if offer["type"] == "weapon":
		var data := WeaponDB.get_weapon(offer["family"], int(offer["tier"]))
		border = data.get_tier_color()
		head = "%s · %s %s" % [tr("SHOP_WEAPON"), tr("SHOP_TIER"), GameConst.TIER_NUMERALS[data.tier - 1]]
		name_text = tr(data.name_key)
		desc = UiKit.weapon_desc(data)
		icon = UiKit.icon_box(UiKit.weapon_icon(data, 1.6), Vector2(0, 84), UiKit.weapon_offset(data))
		if not ok:
			desc += "\n" + tr("BOSS_CHEST_NO_SLOT")
	else:
		var item := ItemDB.get_item(offer["id"])
		border = GameConst.RARITY_COLORS[int(item.rarity)]
		head = "%s · %s" % [tr("SHOP_ITEM"), tr(GameConst.RARITY_KEYS[int(item.rarity)])]
		name_text = tr(item.name_key)
		desc = ItemDB.describe(item)
		icon = UiKit.icon_box(UiKit.item_icon(item, 1.1), Vector2(0, 84))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = CARD_SIZE
	panel.add_theme_stylebox_override("panel", UiKit.card_style(border, 0.05, 6))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(UiKit.label(head, 17, border.lightened(0.3)))
	var nl := UiKit.label(name_text, 26)
	nl.clip_text = true
	box.add_child(nl)
	box.add_child(icon)
	var dl := UiKit.label(desc, 17, Color("e8e0f0"))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(dl)
	var take := UiKit.button(tr("BOSS_CHEST_TAKE"), 24, Vector2(0, 60), Color("b0802a"))
	if ok:
		take.pressed.connect(_on_take.bind(offer))
	elif offer["type"] == "weapon" and _slots.selected >= 0 and RunState.weapons.size() > 1:
		# slot dolu: seçili silah satılır (malzemesi verilir), yerine boss silahı alınır
		take.text = tr("BOSS_CHEST_SWAP").format({"w": WeaponSlots.title_of(RunState.weapons[_slots.selected])})
		take.add_theme_font_size_override("font_size", 19)
		take.pressed.connect(_on_swap.bind(offer))
	else:
		take.disabled = true
	box.add_child(take)
	return panel


func _on_take(offer: Dictionary) -> void:
	if not ShopLogic.take_free(offer):
		Sfx.play(&"deny")
		return
	Sfx.play(&"buy")
	Settings.vibrate(40)
	print("[Vlys] Boss sandığı açıldı: %s" % offer.get("family", offer.get("id", "?")))
	_close()


func _on_swap(offer: Dictionary) -> void:
	var idx := _slots.selected
	var old := WeaponSlots.title_of(RunState.weapons[idx]) if idx >= 0 and idx < RunState.weapons.size() else "?"
	if not ShopLogic.sell(idx):
		Sfx.play(&"deny")
		return
	_slots.selected = -1
	if not ShopLogic.take_free(offer):
		Sfx.play(&"deny")
		_build_cards()
		return
	Sfx.play(&"buy")
	Settings.vibrate(40)
	print("[Vlys] Boss sandığı: %s satıldı, yerine %s_%d alındı" % [old, offer["family"], int(offer["tier"])])
	_close()


func _on_ad_reroll() -> void:
	_ad_reroll.disabled = true
	if await Ads.rewarded("chest_reroll"):
		_offers = ShopLogic.boss_chest_offers(RunState.wave)
		_ad_reroll.visible = false   # sandık başına 1 kez
		Sfx.play(&"level_up", 0.0, 0.9)
		_build_cards()
	_ad_reroll.disabled = false


func _close() -> void:
	RunState.boss_chests = maxi(RunState.boss_chests - 1, 0)
	RunState.save_to_disk()
	visible = false
	finished.emit()
