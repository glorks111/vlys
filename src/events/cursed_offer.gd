class_name CursedOffer
extends Control
## Lanetli dalga teklifi: risk (daha çok ve güçlü zombi) / ödül (malzeme +%75 ve dalga sonunda eşya).

signal chosen(accepted: bool)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.0, 0.08, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	panel.add_theme_stylebox_override("panel", UiKit.card_style(Color("8a3aff"), 0.0, 6))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiKit.label(tr("CURSE_TITLE"), 40, Color("c88aff")))
	var risk := UiKit.label(tr("CURSE_RISK"), 24, Color("ff8a8a"))
	risk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(risk)
	var reward := UiKit.label(tr("CURSE_REWARD"), 24, Color("8aff9a"))
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reward)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var no := UiKit.button(tr("CURSE_DECLINE"), 26, Vector2(240, 72))
	no.pressed.connect(func() -> void: chosen.emit(false))
	row.add_child(no)
	var yes := UiKit.button(tr("CURSE_ACCEPT"), 26, Vector2(240, 72), Color("6a2aaa"))
	yes.pressed.connect(func() -> void: chosen.emit(true))
	row.add_child(yes)
