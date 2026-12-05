class_name SafeAreaMargin
extends MarginContainer
## Ekran çentiği / yuvarlak köşeler / sistem çubukları için güvenli alan.
## Tüm UI içeriğini bu düğümün içine koyun.

@export var extra_margin: int = 16


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_update_margins)
	_update_margins()


func _update_margins() -> void:
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()     # fiziksel piksel
		var window := DisplayServer.window_get_size()
		var vp := get_viewport_rect().size                   # sanal (1280x720 tabanlı) piksel
		if safe.size.x > 0 and window.x > 0 and window.y > 0:
			var sx := vp.x / float(window.x)
			var sy := vp.y / float(window.y)
			left = safe.position.x * sx
			top = safe.position.y * sy
			right = maxf(0.0, (window.x - safe.end.x) * sx)
			bottom = maxf(0.0, (window.y - safe.end.y) * sy)
	add_theme_constant_override("margin_left", int(left) + extra_margin)
	add_theme_constant_override("margin_top", int(top) + extra_margin)
	add_theme_constant_override("margin_right", int(right) + extra_margin)
	add_theme_constant_override("margin_bottom", int(bottom) + extra_margin)
