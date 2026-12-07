class_name NickDialog
extends Control
## İlk açılışta takma ad (nick) sorar: sıralamada bu isim görünür. Sonradan Sıralama ekranından değiştirilebilir.
## Gösterilme koşulu: SaveManager.meta["name_set"] yok. Test/CI argümanlarıyla açılmaz (--nick ile zorlanır).

signal done

const MIN_LEN := 2
const MAX_LEN := 18

var _edit: LineEdit
var _ok: Button
var _err: Label


static func needed() -> bool:
	if GameArgs.has("--nick"):
		return true
	return not bool(SaveManager.meta.get("name_set", false)) and GameArgs.user().is_empty()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.03, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# üst yarıda dursun: telefonda ekran klavyesi alt yarıyı kaplar
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	holder.anchor_bottom = 0.62
	add_child(holder)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.card_style(Color("b8322a"), 0.0, 4))
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := UiKit.label(tr("NICK_TITLE"), 44, Color("ffd84a"))
	title.add_theme_constant_override("outline_size", 8)
	box.add_child(title)
	var sub := UiKit.label(tr("NICK_SUB"), 22, Color("e8e0f0"))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	_edit = LineEdit.new()
	_edit.max_length = MAX_LEN
	_edit.placeholder_text = tr("NICK_PLACEHOLDER")
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.custom_minimum_size = Vector2(0, 70)
	_edit.add_theme_font_size_override("font_size", 32)
	_edit.text_changed.connect(func(_t: String) -> void: _validate())
	_edit.text_submitted.connect(func(_t: String) -> void: _confirm())
	box.add_child(_edit)
	_err = UiKit.label("", 18, Color("ff8a7a"))
	box.add_child(_err)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var dice := UiKit.button(tr("NICK_RANDOM"), 24, Vector2(220, 64), Color("5a4570"))
	dice.pressed.connect(_random)
	row.add_child(dice)
	_ok = UiKit.button(tr("NICK_OK"), 28, Vector2(300, 64), Color("b8322a"))
	_ok.pressed.connect(_confirm)
	row.add_child(_ok)
	_validate()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_edit.grab_focus.call_deferred()


static func clean(n: String) -> String:
	var out := ""
	for ch in n.strip_edges():
		var c := ch.unicode_at(0)
		# harf, rakam, boşluk, _ - . (kontrol karakterleri ve emoji dışarıda)
		if ch == " " or ch in "_-." or (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 0xC0 and c <= 0x24F):
			out += ch
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges().left(MAX_LEN)


func _validate() -> bool:
	var n := clean(_edit.text)
	var ok := n.length() >= MIN_LEN
	_ok.disabled = not ok
	_err.text = "" if ok or _edit.text.strip_edges() == "" else tr("NICK_TOO_SHORT").format({"n": MIN_LEN})
	return ok


func _random() -> void:
	var adj := ["Kanlı", "Son", "Gece", "Paslı", "Sessiz", "Deli", "Kara", "Yalnız"] if TranslationServer.get_locale().begins_with("tr") \
		else ["Bloody", "Last", "Night", "Rusty", "Silent", "Mad", "Dark", "Lone"]
	var noun := ["Kurt", "Avcı", "Kasap", "Kuzgun", "Hayalet", "Kurtarıcı"] if TranslationServer.get_locale().begins_with("tr") \
		else ["Wolf", "Hunter", "Butcher", "Raven", "Ghost", "Ranger"]
	_edit.text = "%s%s%d" % [adj[randi() % adj.size()], noun[randi() % noun.size()], randi_range(10, 99)]
	_edit.caret_column = _edit.text.length()
	_validate()
	Sfx.play(&"swing", -4.0, 1.4)


func _confirm() -> void:
	if not _validate():
		Sfx.play(&"deny")
		return
	Leaderboard.set_player_name(clean(_edit.text))
	SaveManager.meta["name_set"] = true
	SaveManager.save_meta()
	print("[Vlys] Takma ad kaydedildi: %s" % Leaderboard.player_name())
	Sfx.play(&"buy")
	_edit.release_focus()
	done.emit()
	queue_free()
