class_name AchievementToast
extends CanvasLayer
## Başarım açılınca üstten kayan bildirim. Sıradakiler kuyrukta bekler.

var _queue: Array = []   ## AchievementData ya da {"title", "body"} (günlük görev, evrim)
var _panel: PanelContainer
var _title: Label
var _body: Label
var _busy: bool = false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.card_style(UiKit.GOLD, 0.0, 5))
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.custom_minimum_size = Vector2(560, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_panel.add_child(box)
	_title = UiKit.label("", 26, UiKit.GOLD)
	box.add_child(_title)
	_body = UiKit.label("", 20, Color("e8e0f0"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(500, 0)   # genişlik yoksa ilk bildirimde harf harf kaydırıp dev bir kutu oluşturuyordu
	box.add_child(_body)
	_panel.visible = false


func show_achievement(a: AchievementData) -> void:
	_queue.append(a)
	if not _busy:
		_next()


## Genel bildirim (günlük görev tamamlandı, silah evrimi keşfedildi...)
func show_text(title: String, body: String) -> void:
	_queue.append({"title": title, "body": body})
	if not _busy:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		_panel.visible = false
		return
	_busy = true
	var item: Variant = _queue.pop_front()
	if item is Dictionary:
		_title.text = String(item["title"])
		_body.text = String(item["body"])
	else:
		var a: AchievementData = item
		_title.text = tr("ACH_UNLOCKED").format({"name": tr(a.name_key)})
		_body.text = tr("ACH_REWARD").format({"r": Achievements.reward_text(a)})
	_panel.visible = true
	_panel.reset_size()
	var w := _panel.size.x
	_panel.position = Vector2((_panel.get_viewport_rect().size.x - w) * 0.5, -_panel.size.y - 10.0)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_panel, "position:y", 16.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.2)
	tw.tween_property(_panel, "position:y", -_panel.size.y - 10.0, 0.3)
	tw.tween_callback(_next)
