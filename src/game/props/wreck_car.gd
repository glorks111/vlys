class_name WreckCar
extends MapProp
## Terk edilmiş araba: siper (oyuncuyu ve zombileri durdurur). Vurdukça hasar görür,
## parçalanınca malzeme saçar ve yanık bir enkaza dönüşür (artık engel değildir).

const HALF := Vector2(66, 32)

var color: Color = Color("4a5a6e")
var _body: StaticBody2D


func _init() -> void:
	super()
	radius = 46.0
	hits_left = 12
	blocks = true


func _ready() -> void:
	super()
	_body = StaticBody2D.new()
	_body.collision_layer = GameConst.LAYER_WORLD
	_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = HALF * 2.0 - Vector2(8, 8)
	cs.shape = shape
	_body.add_child(cs)
	add_child(_body)


## Dönük dikdörtgenin dışına it (zombiler)
func push_out(pos: Vector2, r: float) -> Vector2:
	var local := (pos - global_position).rotated(-rotation)
	var ext := HALF + Vector2(r, r) * 0.8
	if absf(local.x) >= ext.x or absf(local.y) >= ext.y:
		return pos
	var dx := ext.x - absf(local.x)
	var dy := ext.y - absf(local.y)
	if dx < dy:
		local.x = signf(local.x if local.x != 0.0 else 1.0) * ext.x
	else:
		local.y = signf(local.y if local.y != 0.0 else 1.0) * ext.y
	return global_position + local.rotated(rotation)


func _on_broken() -> void:
	blocks = false
	_body.queue_free()
	Fx.explosion(global_position, 90.0)
	Sfx.play(&"car_crash")
	Events.screen_shake_requested.emit(0.3, 0.2)
	if Game.current:
		MaterialPickup.drop(global_position, 6 + RunState.wave / 2, Enemy.MATERIAL_SCENE, Game.current.pickups_root)
	DangerLog.once("car", "[Vlys] Araba parçalandı")
	z_index = 0   # zeminin (Arena, z=0) üstünde; sahne sırası aktörlerin altında tutar
	queue_redraw()


func _draw() -> void:
	var h := HALF
	var body := Rect2(-h.x, -h.y, h.x * 2, h.y * 2)
	# Yumuşak gölge (sağ alta düşer)
	for i in 4:
		var g := 4.0 * float(3 - i)
		draw_colored_polygon(DrawUtil.rounded_rect_points(Rect2(body.position + Vector2(5, 9) - Vector2(g, g), body.size + Vector2(g, g) * 2.0), 16.0 + g), Color(0, 0, 0, 0.11))
	# Tekerlekler (gövdenin altından taşar)
	for wx in [-44.0, 30.0]:
		for wy in [-h.y - 5.0, h.y - 3.0]:
			DrawUtil.rounded_rect(self, Rect2(wx, wy, 20, 8), 3.0, Color("1a1a1c") if not broken else Color("141210"), 2.0)
			draw_line(Vector2(wx + 4, wy + 4), Vector2(wx + 16, wy + 4), Color(0.35, 0.35, 0.38) if not broken else Color("4a3020"), 1.5)
	if broken:
		_draw_wreck(body)
		return
	var col := color.lerp(Color.WHITE, _flash * 0.5)
	var dmg := 1.0 - hits_left / 12.0
	col = col.darkened(dmg * 0.35)
	var glass := Color("6f8aa0").darkened(dmg * 0.5)
	# Tamponlar (ön +x, arka -x)
	DrawUtil.rounded_rect(self, Rect2(h.x - 8, -h.y + 4, 13, h.y * 2 - 8), 5.0, Color("8a8e94"), 2.5)
	DrawUtil.rounded_rect(self, Rect2(-h.x - 5, -h.y + 5, 12, h.y * 2 - 10), 5.0, Color("7a7e84"), 2.5)
	# Gövde
	DrawUtil.rounded_rect(self, body.grow(-2.0), 15.0, col, 3.0)
	# Kaput çizgileri ve kaput
	draw_line(Vector2(28, -h.y + 7), Vector2(h.x - 8, -h.y + 9), col.darkened(0.3), 1.6, true)
	draw_line(Vector2(28, h.y - 7), Vector2(h.x - 8, h.y - 9), col.darkened(0.3), 1.6, true)
	draw_line(Vector2(36, -6), Vector2(h.x - 12, -4), col.lightened(0.12), 1.4, true)   # kaput kıvrımı
	draw_line(Vector2(36, 6), Vector2(h.x - 12, 4), col.darkened(0.2), 1.4, true)
	# Ön ızgara + farlar
	DrawUtil.rounded_rect(self, Rect2(h.x - 10, -11, 6, 22), 2.0, Color("202226"), 1.5)
	for gy in range(-8, 10, 4):
		draw_line(Vector2(h.x - 9, gy), Vector2(h.x - 5, gy), Color("55585e"), 1.2)
	for fy in [-h.y + 6.0, h.y - 15.0]:
		DrawUtil.rounded_rect(self, Rect2(h.x - 10, fy, 6, 9), 2.5, Color("f2ecc4"), 1.5)
		draw_circle(Vector2(h.x - 7, fy + 3), 1.4, Color(1, 1, 1, 0.9))
	# Stop lambaları
	for ty in [-h.y + 6.0, h.y - 14.0]:
		DrawUtil.rounded_rect(self, Rect2(-h.x + 2, ty, 5, 8), 2.0, Color("b02a24"), 1.5)
	# Kabin: ön cam, tavan, arka cam
	var ws := PackedVector2Array([Vector2(26, -h.y + 7), Vector2(16, -h.y + 10), Vector2(16, h.y - 10), Vector2(26, h.y - 7)])
	DrawUtil.shape(self, ws, glass, 2.5)
	var rear := PackedVector2Array([Vector2(-34, -h.y + 9), Vector2(-26, -h.y + 11), Vector2(-26, h.y - 11), Vector2(-34, h.y - 9)])
	DrawUtil.shape(self, rear, glass.darkened(0.1), 2.5)
	DrawUtil.rounded_rect(self, Rect2(-26, -h.y + 9, 42, h.y * 2 - 18), 7.0, col.darkened(0.08), 2.5)
	# Tavanda metal parlaması
	draw_line(Vector2(-20, -h.y + 14), Vector2(10, -h.y + 14), Color(1, 1, 1, 0.28), 3.0, true)
	draw_line(Vector2(-16, -h.y + 19), Vector2(-2, -h.y + 19), Color(1, 1, 1, 0.16), 2.0, true)
	# Cam yansımaları
	draw_line(Vector2(24, -h.y + 11), Vector2(18, -4), Color(1, 1, 1, 0.45), 2.0, true)
	draw_line(Vector2(-32, -h.y + 13), Vector2(-28, -6), Color(1, 1, 1, 0.3), 1.5, true)
	# Yan aynalar
	for my in [-h.y - 3.0, h.y + 3.0]:
		DrawUtil.ellipse(self, Vector2(18, my), 4.5, 3.0, col.darkened(0.15), 2.0)
	# Kapı çizgileri ve kolları
	for dy in [-h.y + 4.0, h.y - 4.0]:
		draw_line(Vector2(-6, dy), Vector2(-6, dy - signf(dy) * 4.0), col.darkened(0.35), 1.4)
		draw_line(Vector2(-4, dy - signf(dy) * 1.5), Vector2(2, dy - signf(dy) * 1.5), Color("2a2c30"), 1.6)
	# Hasar: kırık cam, pas, ezik
	if dmg > 0.25:
		draw_polyline(PackedVector2Array([Vector2(22, -12), Vector2(19, -4), Vector2(23, 3), Vector2(20, 10)]), Color(0.92, 0.96, 1.0, 0.75), 1.3)
		draw_line(Vector2(19, -4), Vector2(16, -1), Color(0.92, 0.96, 1.0, 0.6), 1.0)
	if dmg > 0.5:
		draw_colored_polygon(DrawUtil.ellipse_points(Vector2(-46, 12), 8.0, 6.0, 10), Color("7a3a1e"))
		draw_colored_polygon(DrawUtil.ellipse_points(Vector2(44, -14), 6.0, 4.0, 10), Color("8a4a26"))
	if dmg > 0.75:
		draw_arc(Vector2(40, 10), 9.0, PI * 0.8, PI * 1.6, 8, col.darkened(0.5), 2.0)


## Yanık enkaz: kömürleşmiş gövde, eriyik camlar, pas ve isli kenarlar
func _draw_wreck(body: Rect2) -> void:
	DrawUtil.rounded_rect(self, body.grow(-2.0), 15.0, Color("2a2421"), 3.0)
	DrawUtil.rounded_rect(self, Rect2(-26, -HALF.y + 9, 42, HALF.y * 2 - 18), 7.0, Color("1c1816"), 2.0)
	for k in 6:
		var p := Vector2(-44 + k * 17, (k % 2) * 14 - 7)
		draw_colored_polygon(DrawUtil.ellipse_points(p, 7.0, 5.0, 10), Color("5a3018"))
		draw_circle(p + Vector2(-1, -1), 2.5, Color("7a4424"))
	draw_line(Vector2(-30, -6), Vector2(20, 8), Color(0, 0, 0, 0.5), 3.0)
	draw_line(Vector2(26, -HALF.y + 7), Vector2(16, HALF.y - 10), Color(0.6, 0.7, 0.75, 0.25), 1.5)
