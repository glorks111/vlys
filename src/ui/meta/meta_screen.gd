class_name MetaScreen
extends Control
## Meta ekranları için ortak iskelet: arka plan, başlık, içerik alanı, alt çubuk (Geri + bilgi).

var title_label: Label
var content: VBoxContainer
var info_label: Label
var bar: HBoxContainer


func build(title: String, scroll: bool = true) -> void:
	get_tree().paused = false
	var bg := ColorRect.new()
	bg.color = GameConst.COLOR_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := SafeAreaMargin.new()
	margin.extra_margin = 4
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	margin.add_child(pad)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	pad.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	title_label = UiKit.label(title, 38, UiKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	var gem := UiKit.label(tr("GEMS").format({"n": MetaProgress.gems()}), 28, Color("7ad8ff"), HORIZONTAL_ALIGNMENT_RIGHT)
	gem.name = "Gems"
	top.add_child(gem)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	if scroll:
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		root.add_child(sc)
		sc.add_child(content)
	else:
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(content)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	root.add_child(bar)
	var back := UiKit.button(tr("BTN_BACK"), 26, Vector2(200, 68))
	back.pressed.connect(_on_back)
	bar.add_child(back)
	info_label = UiKit.label("", 20, Color("d8d0e0"), HORIZONTAL_ALIGNMENT_LEFT)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(info_label)


func refresh_gems() -> void:
	var g := find_child("Gems", true, false) as Label
	if g:
		g.text = tr("GEMS").format({"n": MetaProgress.gems()})


func card(border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.card_style(border, 0.0, 4))
	return p


func _on_back() -> void:
	SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
