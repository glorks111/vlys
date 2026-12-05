@tool
class_name CreatureVisual
extends EntityVisual
## Düşman yaratıkları (yer tutucu çizimler, sağa bakar; set_facing ile aynalanır).
## Tasarım birimi: gövde yarıçapı ~20. Gerçek boyut radius ile ölçeklenir.
## Performans: animasyon 2 kareden oluşur ve sadece kare değişince yeniden çizilir;
## sürekli salınım düğüm konumuyla yapılır (yeniden çizim gerektirmez).

enum Species { BAT, SLIME, SPIDER, BEETLE, MUSHROOM, SCORPION }

@export var species: Species = Species.BAT:
	set(v): species = v; queue_redraw()
@export var radius: float = 20.0:
	set(v): radius = v; queue_redraw()
@export var main_color: Color = Color("8a6bd6"):
	set(v): main_color = v; queue_redraw()
@export var outline_width: float = 3.0:
	set(v): outline_width = v; queue_redraw()

var _frame: int = 0
var _anim_t: float = 0.0
var _bob_t: float = 0.0


func _ready() -> void:
	_anim_t = randf()   # hepsi aynı anda kanat çırpmasın
	_bob_t = randf() * TAU


func _process(delta: float) -> void:
	_anim_t += delta
	var interval := 0.1 if species == Species.BAT else 0.2
	if _anim_t >= interval:
		_anim_t -= interval
		_frame = 1 - _frame
		queue_redraw()
	_bob_t += delta * (9.0 if species == Species.BAT else 6.0)
	match species:
		Species.BAT:
			position.y = sin(_bob_t) * 3.0
		Species.SLIME:
			position.y = 0.0
		_:
			position.y = -absf(sin(_bob_t)) * 1.5


func _draw() -> void:
	var k := radius / 20.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var shadow_y := 26.0 if species == Species.BAT else 17.0
	DrawUtil.shadow(self, Vector2(0, shadow_y), 17.0, 5.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k * facing, k))
	var w := outline_width / k   # çizgi kalınlığı ölçekten bağımsız kalsın
	match species:
		Species.BAT: _draw_bat(w)
		Species.SLIME: _draw_slime(w)
		Species.SPIDER: _draw_spider(w)
		Species.BEETLE: _draw_beetle(w)
		Species.MUSHROOM: _draw_mushroom(w)
		Species.SCORPION: _draw_scorpion(w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _col(c: Color) -> Color:
	return _c(c)


# ---------------- Yarasa ----------------
func _draw_bat(w: float) -> void:
	var body := _col(main_color)
	var wing := _col(main_color.darkened(0.25))
	for side in [-1.0, 1.0]:
		var pts: PackedVector2Array
		if _frame == 0:   # kanatlar yukarıda
			pts = PackedVector2Array([Vector2(6, -2), Vector2(18, -18), Vector2(31, -14), Vector2(26, -6),
					Vector2(22, -9), Vector2(20, -1), Vector2(15, -4), Vector2(11, 4)])
		else:             # kanatlar aşağıda
			pts = PackedVector2Array([Vector2(6, -2), Vector2(20, 2), Vector2(30, 12), Vector2(24, 10),
					Vector2(21, 15), Vector2(16, 8), Vector2(12, 12), Vector2(9, 5)])
		for i in pts.size():
			pts[i] = Vector2(pts[i].x * side, pts[i].y)
		DrawUtil.shape(self, pts, wing, w)
	# Kulaklar
	DrawUtil.shape(self, PackedVector2Array([Vector2(-9, -7), Vector2(-7, -20), Vector2(-1, -10)]), body, w)
	DrawUtil.shape(self, PackedVector2Array([Vector2(1, -10), Vector2(7, -20), Vector2(9, -7)]), body, w)
	DrawUtil.ellipse(self, Vector2(0, 0), 12.0, 11.5, body, w)
	DrawUtil.ellipse(self, Vector2(1, 4), 6.0, 5.0, _col(main_color.lightened(0.3)), 0.0)   # karın
	DrawUtil.eye(self, Vector2(1, -3), 3.6, Vector2(1, 0.5))
	DrawUtil.eye(self, Vector2(8, -3), 3.6, Vector2(1, 0.5))
	# Dişler
	draw_colored_polygon(PackedVector2Array([Vector2(3, 4), Vector2(5, 4), Vector2(4, 7)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(7, 4), Vector2(9, 4), Vector2(8, 7)]), Color.WHITE)


# ---------------- Balçık ----------------
func _draw_slime(w: float) -> void:
	var squash := 1.0 if _frame == 0 else 0.9
	var rx := 19.0 / squash
	var ry := 15.0 * squash
	var pts := PackedVector2Array()
	for i in 17:   # üst kubbe
		var a := PI + PI * i / 16.0
		pts.append(Vector2(cos(a) * rx, 12.0 + sin(a) * ry * 1.45))
	pts.append(Vector2(rx * 0.9, 15))
	pts.append(Vector2(-rx * 0.9, 15))
	DrawUtil.shape(self, pts, _col(main_color), w)
	DrawUtil.ellipse(self, Vector2(-8, -2), 4.0, 2.5, Color(1, 1, 1, 0.55), 0.0)   # parıltı
	var ey := 2.0 + (1.0 - squash) * 10.0
	DrawUtil.eye(self, Vector2(2, ey), 3.8, Vector2(0.8, 0.3))
	DrawUtil.eye(self, Vector2(10, ey), 3.8, Vector2(0.8, 0.3))
	draw_arc(Vector2(6, ey + 6), 2.5, 0.2, PI - 0.2, 8, DrawUtil.OUTLINE, 1.6, true)


# ---------------- Örümcek ----------------
func _draw_spider(w: float) -> void:
	var leg := _col(main_color.darkened(0.35))
	for side in [-1.0, 1.0]:
		for i in 4:
			var sway := (2.5 if (i + _frame) % 2 == 0 else -2.5)
			var base := Vector2(-6 + i * 5.0, side * 4.0)
			var knee := Vector2(-10 + i * 8.0 + sway, side * 15.0)
			var foot := Vector2(-14 + i * 10.0 + sway, side * 22.0)
			DrawUtil.line(self, base, knee, leg, 2.6, w * 0.6)
			DrawUtil.line(self, knee, foot, leg, 2.2, w * 0.6)
	DrawUtil.ellipse(self, Vector2(-7, 0), 13.0, 11.0, _col(main_color), w)   # karın
	DrawUtil.shape(self, PackedVector2Array([Vector2(-11, 0), Vector2(-7, -5), Vector2(-3, 0), Vector2(-7, 5)]),
			_col(Color("ff4f5e")), 0.0)   # sırttaki işaret
	DrawUtil.circle(self, Vector2(9, 0), 8.5, _col(main_color.lightened(0.1)), w)   # baş
	DrawUtil.eye(self, Vector2(10, -3.5), 2.6, Vector2(0.8, 0))
	DrawUtil.eye(self, Vector2(10, 3.5), 2.6, Vector2(0.8, 0))
	draw_circle(Vector2(14.5, -1.5), 1.2, Color("ff4f5e"))
	draw_circle(Vector2(14.5, 1.5), 1.2, Color("ff4f5e"))


# ---------------- Zırhlı böcek ----------------
func _draw_beetle(w: float) -> void:
	var leg := _col(DrawUtil.OUTLINE.lightened(0.15))
	for side in [-1.0, 1.0]:
		for i in 3:
			var sway := (2.0 if (i + _frame) % 2 == 0 else -2.0)
			DrawUtil.line(self, Vector2(-8 + i * 8.0, side * 10.0), Vector2(-10 + i * 9.0 + sway, side * 20.0), leg, 3.0, 0.0)
	DrawUtil.circle(self, Vector2(15, 0), 8.0, _col(DrawUtil.OUTLINE.lightened(0.2)), w)   # baş
	DrawUtil.shape(self, PackedVector2Array([Vector2(19, -4), Vector2(29, -14), Vector2(24, -2)]),
			_col(Color("e8e0c8")), w * 0.7)   # boynuz
	DrawUtil.ellipse(self, Vector2(-2, 0), 19.0, 16.0, _col(main_color), w)   # kabuk
	draw_line(Vector2(-20, 0), Vector2(16, 0), DrawUtil.OUTLINE, w * 0.8, true)
	DrawUtil.ellipse(self, Vector2(-8, -8), 5.0, 2.5, Color(1, 1, 1, 0.45), 0.0)
	DrawUtil.circle(self, Vector2(-10, 7), 2.5, _col(main_color.darkened(0.3)), 0.0)
	DrawUtil.circle(self, Vector2(2, 9), 2.0, _col(main_color.darkened(0.3)), 0.0)
	DrawUtil.eye(self, Vector2(18, -3), 2.4, Vector2(0.7, 0))
	DrawUtil.eye(self, Vector2(18, 3), 2.4, Vector2(0.7, 0))


# ---------------- Patlayan mantar ----------------
func _draw_mushroom(w: float) -> void:
	var hop := 1.5 if _frame == 0 else 0.0
	var stem := _col(Color("f3e2c0"))
	# Ayaklar
	DrawUtil.ellipse(self, Vector2(-5, 15 - hop), 4.0, 2.8, stem, w * 0.8)
	DrawUtil.ellipse(self, Vector2(5, 15 - (1.5 - hop)), 4.0, 2.8, stem, w * 0.8)
	DrawUtil.ellipse(self, Vector2(0, 6), 10.0, 9.0, stem, w)   # sap / gövde
	DrawUtil.eye(self, Vector2(1, 5), 2.8, Vector2(0.8, 0))
	DrawUtil.eye(self, Vector2(7, 5), 2.8, Vector2(0.8, 0))
	draw_arc(Vector2(4, 9.5), 2.0, PI + 0.3, TAU - 0.3, 6, DrawUtil.OUTLINE, 1.5, true)   # kızgın ağız
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		cap.append(Vector2(cos(a) * 21.0, -2.0 + sin(a) * 16.0))
	cap.append(Vector2(18, 0))
	cap.append(Vector2(-18, 0))
	DrawUtil.shape(self, cap, _col(main_color), w)
	for spot in [Vector2(-9, -9), Vector2(3, -13), Vector2(11, -5), Vector2(-14, -2)]:
		draw_circle(spot, 3.2, Color.WHITE)


# ---------------- Dev akrep ----------------
func _draw_scorpion(w: float) -> void:
	var body := _col(main_color)
	var dark := _col(main_color.darkened(0.3))
	for side in [-1.0, 1.0]:
		for i in 3:
			var sway := (2.0 if (i + _frame) % 2 == 0 else -2.0)
			DrawUtil.line(self, Vector2(-8 + i * 7.0, side * 8.0), Vector2(-12 + i * 8.0 + sway, side * 18.0), dark, 2.6, w * 0.6)
		# Kıskaç kolu
		var elbow := Vector2(16, side * 13.0)
		var claw := Vector2(25, side * 15.0)
		DrawUtil.line(self, Vector2(8, side * 6.0), elbow, dark, 3.5, w * 0.6)
		DrawUtil.line(self, elbow, claw, dark, 3.5, w * 0.6)
		var open := 0.5 if _frame == 0 else 0.15
		var up := Vector2.from_angle(-open) * 9.0
		var down := Vector2.from_angle(open) * 9.0
		DrawUtil.shape(self, PackedVector2Array([claw, claw + Vector2(up.x, up.y * side) + Vector2(0, -2 * side),
				claw + Vector2(10, 0)]), body, w * 0.7)
		DrawUtil.shape(self, PackedVector2Array([claw, claw + Vector2(10, 0), claw + Vector2(down.x, down.y * side)]), body, w * 0.7)
	DrawUtil.ellipse(self, Vector2(0, 0), 15.0, 11.0, body, w)   # gövde
	# Kuyruk: sırtın üzerinden öne kıvrılır
	var seg := [Vector2(-14, -2), Vector2(-20, -10), Vector2(-19, -20), Vector2(-12, -27), Vector2(-3, -29)]
	for i in seg.size():
		DrawUtil.circle(self, seg[i], 5.5 - i * 0.5, body, w * 0.8)
	DrawUtil.shape(self, PackedVector2Array([Vector2(-4, -33), Vector2(7, -28), Vector2(-3, -25)]), _col(Color("2b1d2e").lightened(0.3)), w * 0.6)
	DrawUtil.eye(self, Vector2(9, -3), 2.6, Vector2(0.8, 0))
	DrawUtil.eye(self, Vector2(9, 3), 2.6, Vector2(0.8, 0))
	DrawUtil.ellipse(self, Vector2(-4, -4), 4.0, 2.0, Color(1, 1, 1, 0.4), 0.0)
