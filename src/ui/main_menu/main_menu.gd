extends Control
## Ana menü (zombi kıyameti teması). Tamamı koddan kurulur:
##   MenuBackground (kızıl ay, yıkık şehir, sisten gelen sürü, ay ışığında tüfekli hayatta kalan)
##   Sağ sütun: TitleLogo ("DEADWAVE" metalik) + [Devam Et] + OYNA + kare kutucuklar
##   Sol üst: elmas / en iyi dalga göstergeleri
## Akış: OYNA -> Hayatta Kalan seçimi -> Tehlike Kademesi seçimi -> Başlangıç silahı -> oyun.

var _buttons: VBoxContainer
var _settings_open: bool = false


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if GameArgs.has("--play"):   # Web ölçümü: ?play&test-wave=8&perf doğrudan oyuna girer
		get_tree().change_scene_to_file.call_deferred(GameConst.SCENE_GAME)
		return
	Sfx.music(&"menu")
	Ads.show_banner()   # banner yalnızca ana menüde (oyun sırasında joystick'i kapatmasın)
	tree_exiting.connect(Ads.hide_banner)
	add_child(MenuBackground.new())

	var margin := SafeAreaMargin.new()
	margin.extra_margin = 4
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(pad)
	# Sol: sahne (kahraman + sürü, MenuBackground çizer). Sağ: logo + butonlar sütunu
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left)
	left.add_child(_chips())
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(600, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var logo := TitleLogo.new()
	logo.font_size = 124
	logo.subtitle = tr("MENU_SUBTITLE")
	col.add_child(logo)

	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 14)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_buttons)
	if SaveManager.has_run_save():
		var cb := ApocalypseButton.make(tr("MENU_CONTINUE").to_upper(), ApocalypseButton.Icon.CONTINUE)
		cb.min_size = Vector2(600, 66)
		cb.font_px = 26
		cb.pressed.connect(_on_continue)
		_buttons.add_child(cb)
	var play := ApocalypseButton.make(tr("MENU_PLAY").to_upper(), ApocalypseButton.Icon.PLAY, true)
	play.min_size = Vector2(600, 92)
	play.font_px = 40
	play.pressed.connect(_on_play)
	_buttons.add_child(play)
	# Haftalık meydan okuma: herkese aynı kurallar, haftalık sıralama
	var wk := Weekly.setup()
	var names := PackedStringArray()
	for m: StringName in wk["mutators"]:
		names.append(Weekly.mutator_name(m))
	var wb := ApocalypseButton.make("%s: %s" % [tr("MENU_WEEKLY").to_upper(), " · ".join(names)], ApocalypseButton.Icon.DAILY)
	wb.min_size = Vector2(600, 60)
	wb.font_px = 22
	wb.pressed.connect(SceneRouter.go_to.bind(GameConst.SCENE_WEEKLY))
	_buttons.add_child(wb)
	# kare kutucuklar: günlük, sığınak, kod defteri, başarımlar, ayarlar (+ masaüstünde çıkış)
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.add_child(tiles)
	_add_tile(tiles, tr("MENU_T_RANK"), ApocalypseButton.Icon.RANK, SceneRouter.go_to.bind(GameConst.SCENE_LEADERBOARD))
	_add_tile(tiles, "%s %d/3" % [tr("MENU_T_DAILY"), Quests.done_count()], ApocalypseButton.Icon.DAILY, SceneRouter.go_to.bind(GameConst.SCENE_DAILY))
	_add_tile(tiles, tr("MENU_T_SHELTER"), ApocalypseButton.Icon.SHELTER, SceneRouter.go_to.bind(GameConst.SCENE_SHELTER))
	_add_tile(tiles, tr("MENU_T_CODEX"), ApocalypseButton.Icon.BOOK, SceneRouter.go_to.bind(GameConst.SCENE_CODEX))
	_add_tile(tiles, tr("MENU_T_AWARDS"), ApocalypseButton.Icon.TROPHY, SceneRouter.go_to.bind(GameConst.SCENE_ACHIEVEMENTS))
	_add_tile(tiles, tr("MENU_T_SETTINGS"), ApocalypseButton.Icon.GEAR, _open_settings)
	if not (OS.has_feature("mobile") or OS.has_feature("web")):   # mobilde/web'de çıkış gereksiz
		_add_tile(tiles, tr("MENU_T_QUIT"), ApocalypseButton.Icon.EXIT, get_tree().quit)

	var version := UiKit.label(_version_text(), 18, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = -420
	version.offset_top = -34
	version.offset_right = -14
	version.offset_bottom = -8
	add_child(version)
	if not Ads.ad_free():
		add_child(_no_ads_button())

	_intro(logo)
	if NickDialog.needed():   # ilk açılış: sıralamada görünecek takma ad
		add_child(NickDialog.new())
	# biten sezonun ödülü (ayda bir kez; dünya sırası sorulur)
	Season.check_rewards(func(summary: Dictionary) -> void:
		if is_inside_tree():
			add_child.call_deferred(SeasonDialog.new(summary)))
	if "--open-settings" in GameArgs.user():   # CI ekran görüntüsü
		_open_settings()


func _add_tile(parent: Container, text_value: String, kind: ApocalypseButton.Icon, action: Callable) -> void:
	var b := ApocalypseButton.make_tile(text_value, kind)
	b.pressed.connect(action)
	parent.add_child(b)


## Sol üst: elmas + en iyi dalga göstergeleri
func _chips() -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_chip(str(int(SaveManager.meta.get("gems", 0))), true))
	var best := int(SaveManager.meta["stats"].get("best_wave", 0))
	if best > 0:
		box.add_child(_chip(tr("MENU_BEST").format({"n": best}), false))
	var outer := VBoxContainer.new()   # 2. satır: bilet / paket / reklamsız / hediye butonları (sağ sütunu itmesin)
	outer.add_theme_constant_override("separation", 8)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(box)
	box = HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(box)
	var left := Ads.daily_left("gift", Ads.DAILY_GIFTS)
	if left > 0 and Ads.rewarded_ready("gift"):   # ödüllü reklam: günlük hediye
		var gift := UiKit.button(tr("AD_GIFT").format({"n": Ads.DAILY_GIFT_GEMS, "left": left}), 18, Vector2(0, 38), Color("2a6f9a"))
		gift.pressed.connect(func() -> void:
			gift.disabled = true
			if await Ads.rewarded("gift"):
				Ads.daily_use("gift")
				SaveManager.add_gems(Ads.DAILY_GIFT_GEMS)
				Sfx.play(&"buy")
				SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)   # elmas göstergesi tazelensin
			gift.disabled = false)
		box.add_child(gift)
	# Sezon Bileti: kademe + alınabilir ödül sayısı
	var pass_n := SeasonPass.claimable_count()
	var pb := UiKit.button(tr("MENU_PASS").format({"t": SeasonPass.tier(), "m": SeasonPass.TIERS}) + (" · %d!" % pass_n if pass_n > 0 else ""),
			18, Vector2(0, 38), Color("b8781e") if pass_n > 0 else Color("6a5020"))
	pb.pressed.connect(func() -> void:
		UiSound.click()
		SceneRouter.go_to(GameConst.SCENE_PASS))
	box.add_child(pb)
	if Products.starter_offer_left() > 0 and Ads.iap_available():   # Başlangıç Paketi (ilk run'lardan sonra 48 saat ana menüde)
		var sp := UiKit.button(tr("STARTER_MENU"), 18, Vector2(0, 38), Color("c8501e"))
		sp.pressed.connect(func() -> void:
			UiSound.click()
			SaveManager.meta["market_tab"] = 4
			SceneRouter.go_to(GameConst.SCENE_SHELTER))
		box.add_child(sp)
	return outer


## Sol alt: REKLAMLARI KALDIR (her zaman görünür; satın alma yoksa nedenini söyler)
func _no_ads_button() -> Control:
	var b := UiKit.button("", 20, Vector2(330, 74), Color("2f6a24"))
	b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var safe := DisplayServer.get_display_safe_area()
	var inset := 26.0 + (8.0 if safe.position.x > 0 else 0.0)
	b.offset_left = inset
	b.offset_right = inset + 330
	b.offset_top = -inset - 74
	b.offset_bottom = -inset
	# Sol: üstü çizili "AD" simgesi
	var ic := Control.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.position = Vector2(12, 13)
	ic.size = Vector2(48, 48)
	ic.draw.connect(func() -> void:
		var c := Vector2(24, 24)
		ic.draw_circle(c, 23.0, Color("1a1418"))
		ic.draw_circle(c, 20.0, Color("f4efe6"))
		var f := UiFonts.UI if UiFonts.UI else ThemeDB.fallback_font
		var w := f.get_string_size("AD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		ic.draw_string(f, Vector2(24 - w * 0.5, 31), "AD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("1a1418"))
		ic.draw_arc(c, 20.0, 0.0, TAU, 32, Color("e0303a"), 5.0, true)
		ic.draw_line(c + Vector2(-14, -14), c + Vector2(14, 14), Color("e0303a"), 5.0, true))
	b.add_child(ic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.position = Vector2(70, 6)
	col.size = Vector2(250, 62)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	b.add_child(col)
	var t := UiKit.label(tr("NO_ADS_MENU_TITLE"), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	var sub := UiKit.label("", 17, Color("ffd76a"), HORIZONTAL_ALIGNMENT_LEFT)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub)
	var upd := func() -> void:
		if not is_instance_valid(b):
			return
		b.visible = not Ads.ad_free()
		var price := Ads.ad_free_price()
		sub.text = tr("NO_ADS_MENU_SUB").format({"g": Products.NO_ADS_GEMS}) + (" · " + price if price != "" else "")
	upd.call()
	Ads.ad_free_changed.connect(upd)
	b.tree_exiting.connect(func() -> void: Ads.ad_free_changed.disconnect(upd))
	b.pressed.connect(func() -> void:
		UiSound.click()
		if Ads.iap_available():
			Ads.buy_ad_free()
		else:
			Achievements.toast(tr("NO_ADS_TITLE"), tr("IAP_PLAY_ONLY")))
	return b


func _chip(text_value: String, gem: bool) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.05, 0.75)
	st.border_color = Color(0.55, 0.16, 0.12, 0.8)
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.content_margin_left = 12
	st.content_margin_right = 14
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hb)
	if gem:   # elmas ikonu
		var ic := Control.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(24, 26)
		ic.draw.connect(func() -> void:
			var c := Vector2(12, 13)
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, -2), c + Vector2(0, 11), c + Vector2(-10, -2)]), Color("6fe0ff"))
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, -2), c + Vector2(0, -2)]), Color("c8f6ff"))
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -2), c + Vector2(10, -2), c + Vector2(0, 11)]), Color("2fa8d8")))
		hb.add_child(ic)
	var l := UiKit.label(text_value, 20, Color("efe6dc"))
	l.add_theme_font_override("font", UiFonts.spaced(UiFonts.UI, 2))
	hb.add_child(l)
	return p


## Açılış: logo yukarıdan süzülür, butonlar sırayla belirir
func _intro(logo: Control) -> void:
	logo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.7)
	var i := 0
	for b in _buttons.get_children():
		var c := b as Control
		c.modulate.a = 0.0
		var bt := create_tween()
		bt.tween_interval(0.25 + i * 0.08)
		bt.tween_property(c, "modulate:a", 1.0, 0.3)
		i += 1


func _on_play() -> void:
	# İlk kez OYNA'ya basan (hiç oynamamış) oyuncu önce kısa eğitime girer (atlanabilir)
	if not Tutorial.is_done() and int(SaveManager.meta["stats"]["runs"]) == 0 and not SaveManager.has_run_save():
		Tutorial.start_run()
		return
	SceneRouter.go_to(GameConst.SCENE_CHARACTER_SELECT)


func _on_continue() -> void:
	if RunState.load_from_disk():
		SceneRouter.go_to(GameConst.SCENE_GAME)


func _open_settings() -> void:
	if _settings_open:
		return
	_settings_open = true
	var p := SettingsPanel.new()
	p.closed.connect(func() -> void: _settings_open = false)
	add_child(p)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _settings_open:
		get_tree().quit()


## "v0.1.0 · abc1234" — derleme kimliği CI tarafından build_info.txt'ye yazılır.
func _version_text() -> String:
	var text := "v" + str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	if FileAccess.file_exists("res://build_info.txt"):
		text += " · " + FileAccess.get_file_as_string("res://build_info.txt").strip_edges()
	return text
