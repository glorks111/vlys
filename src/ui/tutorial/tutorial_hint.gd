class_name TutorialHint
## Ekranlara ilk açılışta bir kez gösterilen tek cümlelik ipucu şeridi (ör. seviye ödülü, mağaza).

const NODE_NAME := "TutHint"


## corner: false = üst orta, true = sağ alt köşe (üstü dolu ekranlar için, ör. mağaza)
static func show_once(parent: Control, key: String, text: String, corner: bool = false) -> void:
	var existing := parent.get_node_or_null(NODE_NAME)
	var flag := "hint_" + key
	if bool(SaveManager.meta.get(flag, false)):
		if existing:
			existing.queue_free()
		return
	SaveManager.meta[flag] = true
	SaveManager.save_meta()
	if existing:
		return
	var panel := PanelContainer.new()
	panel.name = NODE_NAME
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.12, 0.92)
	sb.border_color = Color("ffcf4a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(text, 22, Color("ffe9a8"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520 if corner else 760, 0)
	if corner:
		panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		panel.offset_right = -24
		panel.offset_bottom = -30
	else:
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.offset_top = 10
	panel.add_child(l)
	parent.add_child(panel)
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.3)
