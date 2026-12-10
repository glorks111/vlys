extends MetaScreen
## ELMAS MARKETİ (eski Sığınak): üç sekme
##  - GELİŞTİRMELER: kalıcı yapılar (her run'a bonus)
##  - KARAKTERLER: kilitli hayatta kalanları elmasla hemen aç (ya da koşulunu tamamla)
##  - TAKVİYELER: tek kullanımlık; sonraki run'da kendiliğinden kullanılır
##  - KIYAFETLER: karakter başına Yedek Kıyafet / Elit Takım (elmas) + ortak kıyafetler (Bilet / Paket); giy
##  - MAĞAZA: gerçek parayla (Google Play): Başlangıç Paketi, Sezon Bileti, elmas paketleri, Reklamları Kaldır
## Test: --shelter-test (elmas ver, her yapıyı bir kez geliştir), --market-tab=N, --iap-test

const TABS := ["MARKET_TAB_UPGRADES", "MARKET_TAB_CHARACTERS", "MARKET_TAB_BOOSTS", "MARKET_TAB_OUTFITS", "MARKET_TAB_STORE"]
const ICONS := {"workshop": "⚒", "infirmary": "✚", "armory": "▤", "garden": "❀", "training": "⚔", "scavenger": "⚙", "lookout": "◉"}

var _tab := 0
var _skin_char := "butcher"   ## KIYAFETLER sekmesinde seçili karakter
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
	if SaveManager.meta.has("market_tab"):   # ana menüdeki Başlangıç Paketi butonu doğrudan MAĞAZA sekmesini açar
		_tab = int(SaveManager.meta["market_tab"])
		SaveManager.meta.erase("market_tab")
	for a in args:
		if a.begins_with("--market-tab="):
			_tab = clampi(int(a.get_slice("=", 1)), 0, TABS.size() - 1)
	var sc := GameArgs.value("--skin-char")
	if sc in CharacterDB.IDS:
		_skin_char = sc
	var auto := GameArgs.value("--iap-auto")   # CI: --iap-test --iap-auto=starter_pack
	if auto != "":
		Ads.iap_buy(auto)
	Ads.ad_free_changed.connect(_on_iap)   # satın alma tamamlandı / fiyatlar geldi
	tree_exiting.connect(func() -> void: Ads.ad_free_changed.disconnect(_on_iap))
	_rebuild()


func _on_iap() -> void:
	if _tab == 4:
		_rebuild()
	else:
		refresh_gems()


func _rebuild() -> void:
	for c in _tab_row.get_children():
		c.queue_free()
	for i in TABS.size():
		var b := UiKit.button(tr(TABS[i]), 22, Vector2(224, 58), Color("b8781e") if i == _tab else Color("5a4570"))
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
		3: _body.add_child(_outfits())
		4: _body.add_child(_store())
	info_label.text = tr(["SHELTER_INFO", "MARKET_CHAR_INFO", "MARKET_BOOST_INFO", "MARKET_OUTFIT_INFO", "MARKET_STORE_INFO"][_tab])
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


# ---------------- Kıyafetler ----------------

func _outfits() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	# karakter seçici (küçük portreler)
	var chars := HBoxContainer.new()
	chars.add_theme_constant_override("separation", 6)
	chars.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(chars)
	for id: String in CharacterDB.IDS:
		var c := CharacterDB.get_character(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(86, 92)
		b.focus_mode = Control.FOCUS_NONE
		var sel := id == _skin_char
		var col := Color("b8781e") if sel else Color("3a3044")
		b.add_theme_stylebox_override("normal", UiKit.card_style(col.lightened(0.3), 0.0, 3, col))
		b.add_theme_stylebox_override("hover", UiKit.card_style(col.lightened(0.5), 0.05, 3, col))
		b.add_theme_stylebox_override("pressed", UiKit.card_style(col.lightened(0.5), 0.1, 3, col))
		var art := UiKit.icon_box(UiKit.character_icon(c, 0.82), Vector2.ZERO, Vector2(0, -4))
		b.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.pressed.connect(func() -> void:
			UiSound.click()
			_skin_char = id
			_rebuild())
		chars.add_child(b)
	var ch := CharacterDB.get_character(_skin_char)
	var title := UiKit.label(tr(ch.name_key), 26, ch.color.lightened(0.3))
	v.add_child(title)
	var g := _grid(6)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	var ids: Array = [""]
	ids.append_array(Cosmetics.char_skins(_skin_char))
	for u: String in Cosmetics.UNIVERSAL:
		ids.append(u)
	for id: String in ids:
		g.add_child(_skin_card(ch, id))
	return v


func _skin_card(ch: CharacterData, id: String) -> Control:
	var owned := Cosmetics.is_owned(id)
	var worn := Cosmetics.equipped(String(ch.id)) == id
	var col := UiKit.GOLD if worn else (Color("8fe03a") if owned else Color("7a6a88"))
	var p := card(col)
	p.custom_minimum_size = Vector2(196, 250)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	p.add_child(box)
	var icon := UiKit.character_icon(ch, 1.15)
	(icon as AdventurerVisual).apply_character(ch, id)
	box.add_child(UiKit.icon_box(icon, Vector2(0, 112), Vector2(0, -6)))
	var nm := UiKit.label(Cosmetics.display_name(id), 19, col.lightened(0.25))
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(nm)
	if worn:
		box.add_child(UiKit.label(tr("SKIN_WORN"), 20, UiKit.GOLD))
	elif owned:
		var b := UiKit.button(tr("SKIN_EQUIP"), 20, Vector2(0, 48), Color("2f8f4e"))
		b.pressed.connect(func() -> void:
			Cosmetics.equip(String(ch.id), id)
			Sfx.play(&"buy")
			_rebuild())
		box.add_child(b)
	elif Cosmetics.price(id) > 0:
		var cost := Cosmetics.price(id)
		var b := UiKit.button(tr("MARKET_BUY").format({"c": cost}), 20, Vector2(0, 48), Color("2f6f8f"))
		b.disabled = MetaProgress.gems() < cost
		b.pressed.connect(func() -> void:
			if Cosmetics.buy(id):
				Cosmetics.equip(String(ch.id), id)
				Sfx.play(&"level_up")
				_rebuild())
		box.add_child(b)
	else:
		var src := String(Cosmetics.UNIVERSAL[id].get("src", "pass"))
		var l := UiKit.label(tr("SKIN_FROM_STARTER") if src == "starter" else tr("SKIN_FROM_PASS"), 15, Color("ffb070"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	return p


# ---------------- Mağaza (gerçek para) ----------------

func _store() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	if not Ads.iap_available():
		var w := UiKit.label(tr("IAP_PLAY_ONLY"), 20, Color("ffb070"))
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.custom_minimum_size = Vector2(900, 0)
		v.add_child(w)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(top)
	if not Products.owns_starter():
		top.add_child(_starter_card())
	top.add_child(_pass_card())
	if not Ads.ad_free():
		top.add_child(_no_ads_card())
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 12)
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(g)
	var i := 0
	for id: String in Products.GEMS:
		g.add_child(_gem_card(id, i))
		i += 1
	return v


func _price_button(id: String, color: Color, size := 24) -> Button:
	var price := Ads.iap_price(id)
	var b := UiKit.button(price if price != "" else "—", size, Vector2(0, 50), color)
	b.disabled = price == ""
	b.pressed.connect(func() -> void:
		UiSound.click()
		Ads.iap_buy(id))
	return b


func _starter_card() -> Control:
	var p := card(Color("ff7a2a"))
	p.custom_minimum_size = Vector2(400, 232)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	box.add_child(UiKit.label(tr("STARTER_TITLE"), 24, Color("ffb070")))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var c := CharacterDB.get_character("courier")
	var icon := UiKit.character_icon(c, 0.8)
	(icon as AdventurerVisual).apply_character(c, Products.STARTER_SKIN)
	row.add_child(UiKit.icon_box(icon, Vector2(100, 66), Vector2(0, -2)))
	row.add_child(UiKit.gem_art(Vector2(110, 66), 3, 1.15))
	var d := UiKit.label(tr("STARTER_DESC").format({"g": Products.STARTER_GEMS, "k": Products.STARTER_KITS,
			"s": Cosmetics.display_name(Products.STARTER_SKIN)}), 16, Color("e8e0f0"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(d)
	box.add_child(UiKit.label(tr("STARTER_ONCE"), 15, Color("ffb070")))
	box.add_child(_price_button(Products.STARTER, Color("c8501e")))
	return p


func _pass_card() -> Control:
	var p := card(UiKit.GOLD)
	p.custom_minimum_size = Vector2(330, 232)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	box.add_child(UiKit.label(tr("PASS_TITLE"), 24, UiKit.GOLD))
	box.add_child(UiKit.label(tr("PASS_TIER").format({"t": SeasonPass.tier(), "m": SeasonPass.TIERS}), 18, Color("e8e0f0")))
	var d := UiKit.label(tr("PASS_STORE_DESC"), 17, Color("e8e0f0"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(d)
	if SeasonPass.is_premium():
		box.add_child(UiKit.label(tr("PASS_ACTIVE"), 20, UiKit.GOLD))
	var b := UiKit.button(tr("PASS_OPEN"), 24, Vector2(0, 50), Color("b8781e"))
	b.pressed.connect(SceneRouter.go_to.bind(GameConst.SCENE_PASS))
	box.add_child(b)
	return p


func _no_ads_card() -> Control:
	var p := card(Color("8fe03a"))
	p.custom_minimum_size = Vector2(330, 232)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	box.add_child(UiKit.label(tr("NO_ADS_TITLE"), 24, Color("8fe03a")))
	var d := UiKit.label(tr("NO_ADS_DESC").format({"g": Products.NO_ADS_GEMS}), 17, Color("e8e0f0"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(d)
	box.add_child(_price_button(Products.REMOVE_ADS, Color("3f7a2a")))
	return p


func _gem_card(id: String, i: int) -> Control:
	var p := card(Color("7ad8ff"))
	p.custom_minimum_size = Vector2(236, 160)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	p.add_child(box)
	var bonus := int(Products.GEM_BONUS[id])
	box.add_child(UiKit.label(tr("GEM_BONUS").format({"n": bonus}) if bonus > 0 else " ", 16, Color("ffd84a")))
	box.add_child(UiKit.gem_art(Vector2(0, 44), i + 1, 1.1))
	box.add_child(UiKit.label(tr("GEM_PACK").format({"n": UiKit.thousands(int(Products.GEMS[id]))}), 22, Color("7ad8ff")))
	box.add_child(_price_button(id, Color("2f6f8f"), 22))
	return p
