class_name DrawUtil
extends RefCounted
## Kalın dış çizgili, hacimli (üstten ışık alan) çizim yardımcıları.
## Yalnızca bir CanvasItem'ın _draw() içinden çağrılır.
## Tüm dolgu şekilleri dikey gradyanla boyanır (üst açık, alt koyu) ve yukarı bakan
## kenarlarına ince bir ışık çizgisi alır: düz 2D kutular yerine hacimli görünüm.

const OUTLINE := Color("2b1d2e")
const LIGHT_TOP := 0.22     ## üst kenar ne kadar açılır
const SHADE_BOTTOM := 0.30  ## alt kenar ne kadar koyulaşır
const SHADOW_TEX := preload("res://assets/fx/soft_shadow.tres")

## Gradyan/ışık detayları. Düşük grafik kalitesinde kapatılır (Settings.apply_quality)
static var shading: bool = true


## Rengin üstten ışık almış / alttan gölgede kalmış hali. t: 0 = üst, 1 = alt
static func shade(col: Color, t: float) -> Color:
	if t < 0.5:
		return col.lerp(col.lightened(LIGHT_TOP), (0.5 - t) * 2.0)
	return col.lerp(col.darkened(SHADE_BOTTOM), (t - 0.5) * 2.0)


## Gradyanlı dolgu (dış çizgisiz)
static func fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if not shading or pts.size() < 3:
		ci.draw_colored_polygon(pts, col)
		return
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var h := maxf(y1 - y0, 0.001)
	var cols := PackedColorArray()
	cols.resize(pts.size())
	for i in pts.size():
		cols[i] = shade(col, (pts[i].y - y0) / h)
	ci.draw_polygon(pts, cols)


static func shape(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float = 3.0,
		outline: Color = OUTLINE) -> void:
	if pts.size() < 3:
		return
	fill(ci, pts, col)
	if shading and col.a > 0.5:
		_rim_light(ci, pts, col)
	if width > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, outline, width, true)


## Yukarı bakan kenarların hemen içine açık renk ışık çizgisi
static func _rim_light(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var h := y1 - y0
	if h < 6.0:
		return
	var light := Color(col.lightened(0.5), 0.55)
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var mid := (a + b) * 0.5
		var e := b - a
		if e.length_squared() < 1.0:
			continue
		var nrm := Vector2(-e.y, e.x).normalized()
		if nrm.dot(mid - c) < 0.0:
			nrm = -nrm
		if nrm.y < -0.45 and mid.y < c.y:
			var inset := -nrm * 2.2
			ci.draw_line(a + inset + e * 0.08, b + inset - e * 0.08, light, 1.8, true)


static func ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Köşeleri yuvarlatılmış dikdörtgen noktaları
static func rounded_rect_points(r: Rect2, radius: float, seg: int = 4) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var corners := [
		[r.position + Vector2(r.size.x - rad, rad), -PI * 0.5],
		[r.position + Vector2(r.size.x - rad, r.size.y - rad), 0.0],
		[r.position + Vector2(rad, r.size.y - rad), PI * 0.5],
		[r.position + Vector2(rad, rad), PI],
	]
	for c in corners:
		for i in seg + 1:
			var a: float = c[1] + PI * 0.5 * i / float(seg)
			pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * rad)
	return pts


static func rounded_rect(ci: CanvasItem, r: Rect2, radius: float, col: Color, width: float = 3.0) -> void:
	shape(ci, rounded_rect_points(r, radius), col, width)


static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, col: Color, width: float = 3.0) -> void:
	shape(ci, ellipse_points(center, rx, ry), col, width)
	if shading and minf(rx, ry) >= 6.0 and col.a > 0.5:
		_specular(ci, center, rx, ry)


static func circle(ci: CanvasItem, center: Vector2, r: float, col: Color, width: float = 3.0) -> void:
	if width > 0.0:
		ci.draw_circle(center, r + width * 0.5, OUTLINE)
	var inner := maxf(r - width * 0.5, 0.5)
	if not shading or inner < 3.0:
		ci.draw_circle(center, inner, col)
		return
	fill(ci, ellipse_points(center, inner, inner, 18 if inner < 10.0 else 24), col)
	if inner >= 6.0 and col.a > 0.5:
		_specular(ci, center, inner, inner)


## Sol üstte küçük, yumuşak parlama (kubbe/hacim hissi)
static func _specular(ci: CanvasItem, center: Vector2, rx: float, ry: float) -> void:
	var p := center + Vector2(-rx * 0.38, -ry * 0.45)
	ci.draw_colored_polygon(ellipse_points(p, rx * 0.26, ry * 0.16, 10), Color(1, 1, 1, 0.22))
	ci.draw_circle(p + Vector2(-rx * 0.05, -ry * 0.02), maxf(minf(rx, ry) * 0.07, 1.0), Color(1, 1, 1, 0.45))


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, width: float = 3.0) -> void:
	if width > 0.0:
		ci.draw_line(a, b, OUTLINE, w + width * 2.0, true)
		ci.draw_circle(a, (w + width * 2.0) * 0.5, OUTLINE)
		ci.draw_circle(b, (w + width * 2.0) * 0.5, OUTLINE)
	ci.draw_line(a, b, col, w, true)
	ci.draw_circle(a, w * 0.5, col)
	ci.draw_circle(b, w * 0.5, col)
	if shading and w >= 5.0:
		# Çubuğun üst kısmına ince ışık şeridi (silindir hissi)
		var d := (b - a)
		if d.length_squared() > 4.0:
			var nrm := Vector2(-d.y, d.x).normalized()
			if nrm.y > 0.0:
				nrm = -nrm
			var off := nrm * w * 0.22
			ci.draw_line(a + off, b + off, Color(col.lightened(0.45), 0.6), maxf(w * 0.22, 1.0), true)


## Yumuşak, kenarları bulanık gölge: tek radyal gradyan dokusu (hızlı, toplu çizilir)
static func soft_shadow(ci: CanvasItem, center: Vector2, rx: float, ry: float, strength: float = 1.0) -> void:
	var half := Vector2(rx, ry) * 1.48
	ci.draw_texture_rect(SHADOW_TEX, Rect2(center - half, half * 2.0), false, Color(1, 1, 1, strength))


## Geriye dönük uyum: tüm eski gölge çağrıları artık yumuşak gölge çizer
static func shadow(ci: CanvasItem, center: Vector2, rx: float, ry: float) -> void:
	soft_shadow(ci, center, rx, ry)


## Sevimli göz: beyaz + bebek + parıltı
static func eye(ci: CanvasItem, center: Vector2, r: float, pupil_shift: Vector2 = Vector2.ZERO) -> void:
	ci.draw_circle(center, r + 1.5, OUTLINE)
	ci.draw_circle(center, r, Color.WHITE)
	ci.draw_circle(center + pupil_shift, r * 0.6, OUTLINE)
	ci.draw_circle(center + pupil_shift + Vector2(-r * 0.2, -r * 0.25), r * 0.22, Color.WHITE)
