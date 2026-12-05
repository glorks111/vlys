class_name ItemIcon
extends Node2D
## Eşya için yer tutucu ikon: renkli rozet + baş harf. Sprite gelince icon dokusu çizilir.

var item: ItemData:
	set(v): item = v; queue_redraw()


func _draw() -> void:
	if item == null:
		return
	if item.icon:
		draw_texture(item.icon, -item.icon.get_size() * 0.5)
		return
	var ring: Color = GameConst.RARITY_COLORS[int(item.rarity)]
	draw_circle(Vector2(0, 4), 34.0, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 34.0, UiKit.OUTLINE)
	draw_circle(Vector2.ZERO, 31.0, ring)
	draw_circle(Vector2.ZERO, 25.0, UiKit.OUTLINE)
	draw_circle(Vector2.ZERO, 23.0, item.color)
	draw_circle(Vector2(-8, -9), 6.0, Color(1, 1, 1, 0.45))
	var font := ThemeDB.fallback_font
	var letter := TranslationServer.translate(item.name_key).substr(0, 1).to_upper()
	var fs := 30
	var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, Vector2(-w * 0.5, 11), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, UiKit.OUTLINE)
	draw_string(font, Vector2(-w * 0.5, 11), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
