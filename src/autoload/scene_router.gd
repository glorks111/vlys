extends CanvasLayer
## Sahne geçişleri (kararma efektiyle). Tüm sahne değişimleri buradan yapılır:
##   SceneRouter.go_to(GameConst.SCENE_GAME)

const FADE_TIME := 0.2

var _fade: ColorRect
var _busy: bool = false
var _rotate_hint: Control


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color("1b1426")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	_build_rotate_hint()
	get_viewport().size_changed.connect(_update_rotate_hint)
	_update_rotate_hint()


## Oyun yatay ekran içindir. (Android'de yön kilitli; web'de telefon dik tutulursa uyarı gösterilir.)
func _build_rotate_hint() -> void:
	_rotate_hint = ColorRect.new()
	(_rotate_hint as ColorRect).color = Color("1b1426")
	_rotate_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_hint.mouse_filter = Control.MOUSE_FILTER_STOP
	var label := Label.new()
	label.text = "ROTATE_DEVICE"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 64)
	_rotate_hint.add_child(label)
	_rotate_hint.visible = false
	add_child(_rotate_hint)


func _update_rotate_hint() -> void:
	var vp := get_viewport().get_visible_rect().size
	var portrait := vp.y > vp.x
	_rotate_hint.visible = portrait
	if portrait and not get_tree().paused and get_tree().current_scene is Game:
		var game := get_tree().current_scene as Game
		game.pause_from_outside()


func go_to(scene_path: String) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP   # geçiş sırasında dokunmaları yut
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, FADE_TIME)
	await tw.finished

	get_tree().paused = false
	Pools.clear_all()
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("Sahne yüklenemedi: %s (%s)" % [scene_path, error_string(err)])
	await get_tree().process_frame
	await get_tree().process_frame

	tw = create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, FADE_TIME)
	await tw.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
