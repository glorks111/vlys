class_name SeasonDialog
extends Control
## Biten sezonun ödül penceresi (ana menüde bir kez): sıra, yüzdelik dilim, elmas ve rozet.
## Veri: Season.grant() özeti {season, rank, total, tier, gems, badge}

var info: Dictionary = {}


func _init(summary: Dictionary = {}) -> void:
	info = summary


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	var tier := String(info.get("tier", "joined"))
	var col := Color("ffd84a") if tier == "first" else (Color("d8dde6") if tier == "top3" else (Color("e0a070") if tier == "top10" else Color("b8322a")))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.card_style(col, 0.0, 4))
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := UiKit.label(tr("SEASON_END_TITLE").format({"name": Season.display(String(info.get("season", Season.previous())))}), 38, Color("ffd84a"))
	title.add_theme_constant_override("outline_size", 8)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var rank := int(info.get("rank", 0))
	var total := int(info.get("total", 0))
	box.add_child(UiKit.label(tr("SEASON_END_RANK").format({"rank": UiKit.thousands(rank), "total": UiKit.thousands(total),
			"pct": maxi(ceili(100.0 * rank / maxi(total, 1)), 1)}), 28, Color("e8e0f0")))
	box.add_child(UiKit.label(tr("SEASON_TIER_" + tier.to_upper()), 30, col))
	var gems := UiKit.label("+%d  %s" % [int(info.get("gems", 0)), tr("SEASON_GEMS")], 34, Color("7fe0ff"))
	gems.add_theme_constant_override("outline_size", 6)
	box.add_child(gems)
	if bool(info.get("badge", false)):
		box.add_child(UiKit.label(tr("SEASON_BADGE"), 22, col))
	var sub := UiKit.label(tr("SEASON_NEW").format({"name": Season.display(Season.current())}), 20, Color("a8a0b0"))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	var ok := UiKit.button(tr("SEASON_OK"), 28, Vector2(300, 64), Color("b8322a"))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func() -> void:
		Sfx.play(&"buy")
		queue_free())
	box.add_child(ok)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	Sfx.play(&"buy")
