class_name SafeAreaMargin
extends MarginContainer
## Ekran çentiği / yuvarlak köşeler / sistem çubukları için güvenli alan.
## Tüm UI içeriğini bu düğümün içine koyun.
## Not: tam ekran reklam (dikey olabilir) açılıp kapanırken Android bir an tutarsız güvenli alan / pencere
## boyutu bildirebilir; o değerle kalınca ekran içeriği ekran dışına itilir (yalnızca karartma görünür).
## Bu yüzden: görünür olunca ve uygulama odağı dönünce yeniden ölçülür, mantıksız değerler sınırlanır.

@export var extra_margin: int = 16

const MAX_SIDE := 0.12   ## bir kenarın güvenli alan payı en fazla ekranın %12'si (çentik ~%3-6)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_update_margins)
	visibility_changed.connect(_update_margins)
	_update_margins()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_update_margins()
		# döndürme / reklam kapanışı sonrası değerler birkaç kare sonra oturur
		get_tree().create_timer(0.5, true, false, true).timeout.connect(_update_margins)


func _update_margins() -> void:
	if not is_inside_tree():
		return
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()     # fiziksel piksel
		var window := DisplayServer.window_get_size()
		var vp := get_viewport_rect().size                   # sanal (1280x720 tabanlı) piksel
		# Güvenli alan pencereyle aynı yönde değilse (döndürme sürüyor) yok say
		var same_dir := (safe.size.x >= safe.size.y) == (window.x >= window.y)
		if safe.size.x > 0 and window.x > 0 and window.y > 0 and same_dir:
			var sx := vp.x / float(window.x)
			var sy := vp.y / float(window.y)
			left = clampf(safe.position.x * sx, 0.0, vp.x * MAX_SIDE)
			top = clampf(safe.position.y * sy, 0.0, vp.y * MAX_SIDE)
			right = clampf((window.x - safe.end.x) * sx, 0.0, vp.x * MAX_SIDE)
			bottom = clampf((window.y - safe.end.y) * sy, 0.0, vp.y * MAX_SIDE)
	add_theme_constant_override("margin_left", int(left) + extra_margin)
	add_theme_constant_override("margin_top", int(top) + extra_margin)
	add_theme_constant_override("margin_right", int(right) + extra_margin)
	add_theme_constant_override("margin_bottom", int(bottom) + extra_margin)
	_check_fit.call_deferred()


## Son güvenlik: içerik ekranla hiç kesişmiyorsa (ekran dışına itilmiş) güvenli alanı yok say
func _check_fit() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or get_child_count() == 0:
		return
	var screen := get_viewport_rect()
	for c in get_children():
		var ctl := c as Control
		if ctl and ctl.visible and not ctl.get_global_rect().intersects(screen):
			print("[Vlys] Güvenli alan içeriği ekran dışına itti, sıfırlandı")
			for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
				add_theme_constant_override(side, extra_margin)
			return
