extends Node
## Kodla çizilen görselleri (zombi kareleri, XP kristali) bir kez büyük bir doku atlasına "pişirir".
## Neden: bu motorun 2D (GL Compatibility) çiziminde her çokgen ayrı bir çizim komutu; zombi başına
## ~40 komut, 100 zombide binlerce komut demek (Web/telefonda takılma). Atlastan çizilen Sprite2D'ler
## aynı dokuyu paylaştığı için tek komutta toplanır.
##
## Atlas sayfası = SubViewport (şeffaf, yalnızca yeni hücre eklenince bir kez yeniden çizilir).
## Renkler önçarpımlı (premultiplied) saklanır: sprite'lar PREMULT_MATERIAL ile çizilmeli.

const PAGE_SIZE := 3072   ## tek sayfa yeterli olmalı (çok sayfada doku karışması görüldü)
const PAD := 2
const PREMULT_MATERIAL := preload("res://src/core/premult_material.tres")
## İki sıfırlama arası en az bu kadar ms. Sıfırlamadan sonra gereken hücreler sayfaya sığmazsa
## (sonsuz modda çok renk/boy çeşidi) sıfırlama kendini aynı karede tekrar tetikleyip oyunu
## kilitliyordu ("boss sonrası siyah ekran"). Artık bu sürede taşan zombi hücresi yedek hücre alır.
const MIN_RESET_MS := 2000

## Atlas temizlendi: hücre kullanan herkes yeniden istemeli
signal atlas_reset

var _pages: Array[SubViewport] = []
var _cursor := Vector2i.ZERO     # sıradaki hücrenin sol üstü (raf paketleme)
var _shelf_h := 0
var _cells: Dictionary = {}       # key -> {"tex": Texture2D, "rect": Rect2}
var _last_reset_ms: int = -100000
var resets: int = 0               ## test/perf günlüğü için


## key ile önbellekteki hücreyi döndürür; yoksa painter(ci: Node2D) ile çizip ekler.
## half: hücrenin merkezden yarı boyutu (piksel). Çizim merkez (0,0) etrafında yapılır.
## painter_owner: çizimi yapacak nesne bir Node ise hücreye çocuk olarak eklenir (ömrünü atlas yönetir).
func cell(key: String, half: Vector2, painter: Callable, painter_owner: Node = null) -> Dictionary:
	if _cells.has(key):
		if painter_owner:
			painter_owner.free()
		return _cells[key]
	var sz := Vector2i(ceili(half.x * 2.0) + PAD * 2, ceili(half.y * 2.0) + PAD * 2)
	if _pages.is_empty():
		_new_page()
	elif not _fits(sz):
		if key.begins_with("z|") and Time.get_ticks_msec() - _last_reset_ms < MIN_RESET_MS:
			if painter_owner:
				painter_owner.free()
			return _fallback(key)
		_reset()
	if _cursor.x + sz.x > PAGE_SIZE:
		_cursor = Vector2i(0, _cursor.y + _shelf_h)
		_shelf_h = 0
	var page := _pages[-1]
	var n := Node2D.new()
	n.position = Vector2(_cursor) + Vector2(PAD, PAD) + half
	n.draw.connect(painter.bind(n))
	page.add_child(n)
	if painter_owner:
		n.add_child(painter_owner)
	var c := {"tex": page.get_texture(), "rect": Rect2(Vector2(_cursor) + Vector2(PAD, PAD), half * 2.0)}
	_cells[key] = c
	_cursor.x += sz.x
	_shelf_h = maxi(_shelf_h, sz.y)
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	return c


func cached(key: String) -> Dictionary:
	return _cells.get(key, {})


## Bir Sprite2D'yi hücreyi gösterecek şekilde ayarlar (merkez = hücre merkezi)
func apply(sprite: Sprite2D, c: Dictionary) -> void:
	sprite.texture = c["tex"]
	sprite.region_enabled = true
	sprite.region_rect = c["rect"]
	sprite.centered = true


func _fits(sz: Vector2i) -> bool:
	var y := _cursor.y
	var x := _cursor.x
	if x + sz.x > PAGE_SIZE:
		y += _shelf_h
	return y + sz.y <= PAGE_SIZE and sz.x <= PAGE_SIZE


## Sayfa yeni doldu: aynı türün (yoksa herhangi bir zombinin) aynı animasyon karesini geçici olarak döndürür.
## "fallback" işaretli hücre alan görsel kısa süre sonra yeniden dener.
func _fallback(key: String) -> Dictionary:
	var parts := key.split("|")
	var pre := "z|%s|" % parts[1]
	var frame := "|" + parts[parts.size() - 1]
	var any: Dictionary = {}
	for k: String in _cells:
		if not (k.begins_with("z|") and k.ends_with(frame)):
			continue
		if k.begins_with(pre):
			return _mark(_cells[k])
		if any.is_empty():
			any = _cells[k]
	return _mark(any)


func _mark(c: Dictionary) -> Dictionary:
	var d := c.duplicate()
	d["fallback"] = true
	return d


## Sayfa doldu: tek sayfayı temizle, görseller hücrelerini yeniden istesin (atlas_reset)
func _reset() -> void:
	_last_reset_ms = Time.get_ticks_msec()
	resets += 1
	print("[Vlys] Sprite atlası doldu, yeniden kuruluyor (%d hücre)" % _cells.size())
	for c in _pages[0].get_children():
		c.queue_free()
	_cells.clear()
	_cursor = Vector2i.ZERO
	_shelf_h = 0
	atlas_reset.emit.call_deferred()


func _new_page() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(PAGE_SIZE, PAGE_SIZE)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(vp)
	_pages.append(vp)
	_cursor = Vector2i.ZERO
	_shelf_h = 0
