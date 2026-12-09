class_name SettingsPanel
extends Control
## Ayarlar penceresi (üst üste açılan modal): Müzik / Efekt sesi, ekran sarsıntısı, titreşim,
## hasar sayıları, dil. Değişiklikler anında uygulanır ve kaydedilir (Settings autoload).

signal closed

var _rows: VBoxContainer
var _locale: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("1e1c1f")
	st.border_color = Color("8a3a24")
	st.set_border_width_all(4)
	st.set_corner_radius_all(8)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 16
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)
	# Satırlar ekrana sığmazsa kaydırılır (alçak/yatay ekranda Kapat butonu dışarıda kalmasın)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	var fit := func() -> void:
		scroll.custom_minimum_size = Vector2(620, minf(_rows.get_combined_minimum_size().y, get_viewport_rect().size.y - 60.0))
	_rows.minimum_size_changed.connect(fit)
	fit.call_deferred()
	_build()
	Events.settings_changed.connect(_on_locale_maybe_changed)
	Ads.ad_free_changed.connect(_build)   # fiyat geldi / satın alındı


func _build() -> void:
	_locale = Settings.locale
	for c in _rows.get_children():
		c.queue_free()
	_rows.add_child(UiKit.label(tr("SETTINGS_TITLE"), 32, Color("ff7a4a")))
	_slider_row(tr("SETTINGS_MUSIC"), "music_volume")
	_slider_row(tr("SETTINGS_SFX"), "sfx_volume")
	_toggle_row(tr("SETTINGS_SHAKE"), "screen_shake")
	_toggle_row(tr("SETTINGS_VIBRATION"), "vibration")
	_toggle_row(tr("SETTINGS_DAMAGE_NUMBERS"), "damage_numbers")
	var gfx := _row(tr("SETTINGS_GRAPHICS"))
	var qnames := {"auto": "SETTINGS_Q_AUTO", "high": "SETTINGS_Q_HIGH", "low": "SETTINGS_Q_LOW"}
	var qcols := {"auto": Color("3f6a8a"), "high": Color("3f7a2a"), "low": Color("7a5a2a")}
	var qb := UiKit.button(tr(qnames[Settings.quality]), 24, Vector2(220, 52), qcols[Settings.quality])
	qb.pressed.connect(func() -> void:
		UiSound.click()
		var order := ["auto", "high", "low"]
		Settings.set_option("quality", order[(order.find(Settings.quality) + 1) % order.size()])
		_build())
	gfx.add_child(qb)
	_toggle_row(tr("SETTINGS_FPS"), "show_fps")
	var lang := _row(tr("SETTINGS_LANGUAGE"))
	var lb := UiKit.button("Türkçe" if Settings.locale == "tr" else "English", 24, Vector2(220, 52), Color("5a4a40"))
	lb.pressed.connect(func() -> void:
		UiSound.click()
		Settings.set_option("locale", "en" if Settings.locale == "tr" else "tr"))
	lang.add_child(lb)
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path == GameConst.SCENE_MAIN_MENU:   # run sırasında değil, yalnızca menüden
		var tut := _row(tr("SETTINGS_TUTORIAL"))
		var tb := UiKit.button(tr("SETTINGS_TUTORIAL_PLAY"), 24, Vector2(220, 52), Color("3f6a8a"))
		tb.pressed.connect(func() -> void:
			UiSound.click()
			Tutorial.start_run())
		tut.add_child(tb)
	if Ads.billing or Ads.ad_free() or GameArgs.has("--iap-test"):   # Reklamları Kaldır (satın alma)
		var nr := _row(tr("SETTINGS_NO_ADS"))
		if Ads.ad_free():
			nr.add_child(UiKit.label(tr("NO_ADS_OWNED"), 22, Color("8ad26a")))
		else:
			var price := Ads.ad_free_price()
			var bb := UiKit.button(tr("NO_ADS_BUY").format({"p": price}) if price != "" else tr("NO_ADS_WAIT"), 22, Vector2(220, 52), Color("3f7a2a"))
			bb.disabled = price == ""
			bb.pressed.connect(func() -> void:
				UiSound.click()
				Ads.buy_ad_free())
			nr.add_child(bb)
		if Ads.billing:
			var rb := UiKit.button(tr("NO_ADS_RESTORE"), 20, Vector2(150, 52), Color("3f6a8a"))
			rb.pressed.connect(func() -> void:
				UiSound.click()
				Ads.billing.refresh_purchases())
			nr.add_child(rb)
	var ad_info := UiKit.label(tr("SETTINGS_AD_STATUS") + ": " + Ads.status_text(), 16, Color("a8b0b8"))
	ad_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ad_info.custom_minimum_size.x = 600
	_rows.add_child(ad_info)
	if Ads.is_native() and Ads._native.privacy_options_required():   # AB: reklam izinlerini değiştirme (zorunlu)
		var pr := _row(tr("SETTINGS_PRIVACY"))
		var pb := UiKit.button(tr("SETTINGS_PRIVACY_OPEN"), 24, Vector2(220, 52), Color("3f6a8a"))
		pb.pressed.connect(func() -> void: Ads._native.show_privacy_options())
		pr.add_child(pb)
	var close := ApocalypseButton.make(tr("BTN_CLOSE"), ApocalypseButton.Icon.NONE)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close)
	_rows.add_child(close)


func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, 52)
	var l := UiKit.label(title, 26, Color("e8e2da"), HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	_rows.add_child(row)
	return row


func _slider_row(title: String, key: String) -> void:
	var row := _row(title)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Settings.get(key))
	s.custom_minimum_size = Vector2(260, 48)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("8fe03a")
	grab.set_corner_radius_all(4)
	grab.content_margin_top = 6
	grab.content_margin_bottom = 6
	var track := StyleBoxFlat.new()
	track.bg_color = Color("3a3438")
	track.set_corner_radius_all(4)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", grab)
	s.add_theme_stylebox_override("grabber_area_highlight", grab)
	var pct := UiKit.label("%d%%" % roundi(s.value * 100.0), 22, Color("cfc8c0"))
	pct.custom_minimum_size = Vector2(70, 0)
	s.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % roundi(v * 100.0)
		Settings.set_option(key, v))
	s.drag_ended.connect(func(_c: bool) -> void: UiSound.click())
	row.add_child(s)
	row.add_child(pct)


func _toggle_row(title: String, key: String) -> void:
	var row := _row(title)
	var on := bool(Settings.get(key))
	var b := UiKit.button(tr("SETTINGS_ON") if on else tr("SETTINGS_OFF"), 24, Vector2(140, 52), Color("3f7a2a") if on else Color("6a3030"))
	b.pressed.connect(func() -> void:
		UiSound.click()
		Settings.set_option(key, not bool(Settings.get(key)))
		_build())
	row.add_child(b)


## Yalnızca dil değişince yeniden kur (kaydırıcı sürüklenirken kurulursa kaydırıcı silinir)
func _on_locale_maybe_changed() -> void:
	if Settings.locale != _locale:
		_build.call_deferred()


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close()
