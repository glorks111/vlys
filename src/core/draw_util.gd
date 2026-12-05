class_name DrawUtil
extends RefCounted
## Kalın dış çizgili çizim yardımcıları. Yalnızca bir CanvasItem'ın _draw() içinden çağrılır.

const OUTLINE := Color("2b1d2e")


static func shape(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float = 3.0,
		outline: Color = OUTLINE) -> void:
	ci.draw_colored_polygon(pts, col)
	if width > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, outline, width, true)


static func ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, col: Color, width: float = 3.0) -> void:
	shape(ci, ellipse_points(center, rx, ry), col, width)


static func circle(ci: CanvasItem, center: Vector2, r: float, col: Color, width: float = 3.0) -> void:
	if width > 0.0:
		ci.draw_circle(center, r + width * 0.5, OUTLINE)
	ci.draw_circle(center, maxf(r - width * 0.5, 0.5), col)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, width: float = 3.0) -> void:
	if width > 0.0:
		ci.draw_line(a, b, OUTLINE, w + width * 2.0, true)
		ci.draw_circle(a, (w + width * 2.0) * 0.5, OUTLINE)
		ci.draw_circle(b, (w + width * 2.0) * 0.5, OUTLINE)
	ci.draw_line(a, b, col, w, true)
	ci.draw_circle(a, w * 0.5, col)
	ci.draw_circle(b, w * 0.5, col)


## Gölge (çizgisiz yarı saydam elips)
static func shadow(ci: CanvasItem, center: Vector2, rx: float, ry: float) -> void:
	ci.draw_colored_polygon(ellipse_points(center, rx, ry, 16), Color(0, 0, 0, 0.22))


## Sevimli göz: beyaz + bebek + parıltı
static func eye(ci: CanvasItem, center: Vector2, r: float, pupil_shift: Vector2 = Vector2.ZERO) -> void:
	ci.draw_circle(center, r + 1.5, OUTLINE)
	ci.draw_circle(center, r, Color.WHITE)
	ci.draw_circle(center + pupil_shift, r * 0.6, OUTLINE)
	ci.draw_circle(center + pupil_shift + Vector2(-r * 0.2, -r * 0.25), r * 0.22, Color.WHITE)
