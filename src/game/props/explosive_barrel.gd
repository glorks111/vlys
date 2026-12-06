class_name ExplosiveBarrel
extends MapProp
## Patlayan varil: 2 vuruşta fitili yanar, kısa süre sonra patlar. Zombilere büyük alan hasarı,
## yakındaki oyuncuya da hasar; diğer varilleri zincirleme patlatır.

const BLAST_RADIUS := 170.0

var _fuse: float = -1.0


func _init() -> void:
	super()
	radius = 22.0
	hits_left = 2


func _on_broken() -> void:
	_fuse = 0.35


func _process(delta: float) -> void:
	super(delta)
	if _fuse >= 0.0:
		_fuse -= delta
		queue_redraw()
		if _fuse <= 0.0:
			_explode()


func _explode() -> void:
	var at := global_position
	var wave := RunState.wave
	Combat.explode(at, BLAST_RADIUS, 30.0 + wave * 7.0, 0.1, 1.5, 14.0, 0.0, [], &"barrel")
	var p := Game.get_player()
	if p and p.global_position.distance_to(at) <= BLAST_RADIUS * 0.8:
		p.damage_tag = "varil"
		p.take_damage(maxf(2.0, p.max_hp * 0.12))
	Events.screen_shake_requested.emit(0.45, 0.3)
	DangerLog.once("barrel", "[Vlys] Varil patladı")
	queue_free()
	MapProp.hit_circle(at, BLAST_RADIUS)   # zincirleme


func _draw() -> void:
	var lit := _fuse >= 0.0 and fmod(_fuse * 20.0, 2.0) < 1.0
	DrawUtil.soft_shadow(self, Vector2(3, 6), 22.0, 8.0, 1.3)
	var red := Color("b3261e").lerp(Color.WHITE, _flash * 0.6)
	if lit:
		red = Color("ffdd55")
	var ol := Color("2a1210")
	# Gövde: silindir gölgelendirme (sol-orta parlak, sağ kenar koyu)
	var x0 := -17.0
	var x1 := 17.0
	var top := -38.0
	var bot := 4.0
	draw_rect(Rect2(x0 - 2, top, x1 - x0 + 4, bot - top + 2), ol)
	_cylinder(x0, x1, top, bot, red)
	# Metal halkalar (çıkıntılı, üstte ışık çizgisi)
	for y in [-29.0, -11.0]:
		_cylinder(x0 - 1.5, x1 + 1.5, y, y + 4.5, red.darkened(0.3))
		draw_line(Vector2(x0, y + 0.8), Vector2(x1, y + 0.8), Color(1, 1, 1, 0.25), 1.0)
		draw_line(Vector2(x0 - 1.5, y + 4.5), Vector2(x1 + 1.5, y + 4.5), ol, 1.2)
	# Alt kenar ve kapak
	draw_arc(Vector2(0, bot - 1), 17.0, 0.15, PI - 0.15, 12, ol, 2.0)
	draw_colored_polygon(DrawUtil.ellipse_points(Vector2(0, top), 17.0, 6.0, 20), red.lightened(0.12))
	draw_colored_polygon(DrawUtil.ellipse_points(Vector2(0, top + 0.8), 13.5, 4.2, 18), red.darkened(0.12))
	var rim := DrawUtil.ellipse_points(Vector2(0, top), 17.0, 6.0, 20)
	rim.append(rim[0])
	draw_polyline(rim, ol, 2.0, true)
	# Tapa
	draw_colored_polygon(DrawUtil.ellipse_points(Vector2(6, top), 3.6, 1.6, 10), Color("6a6c70"))
	draw_circle(Vector2(5.2, top - 0.6), 1.0, Color(1, 1, 1, 0.6))
	# Tehlike işareti
	var tri := PackedVector2Array([Vector2(0, -25), Vector2(-9, -13.5), Vector2(9, -13.5)])
	draw_colored_polygon(tri, Color("f2c230"))
	tri.append(tri[0])
	draw_polyline(tri, ol, 1.6, true)
	draw_line(Vector2(0, -22), Vector2(0, -17), Color("1a1010"), 2.0)
	draw_circle(Vector2(0, -15.2), 1.0, Color("1a1010"))
	# Pas akıntısı ve ezik
	draw_line(Vector2(-11, -7), Vector2(-12, 1), Color(0.45, 0.2, 0.08, 0.7), 2.0)
	draw_line(Vector2(12, -26), Vector2(12.5, -20), Color(0.45, 0.2, 0.08, 0.6), 1.5)
	draw_arc(Vector2(9, -3), 4.0, PI * 0.9, PI * 1.9, 6, red.darkened(0.45), 1.4)
	if hits_left < 2 and not broken:
		draw_polyline(PackedVector2Array([Vector2(-10, -34), Vector2(-4, -27), Vector2(-6, -22), Vector2(2, -18)]), Color(0.1, 0.05, 0.05), 2.0)
		draw_circle(Vector2(-6, -22), 2.0, Color(0.95, 0.75, 0.2, 0.8))   # sızıntı


## Dikey şeritlerle silindir gölgelendirme
func _cylinder(x0: float, x1: float, y0: float, y1: float, col: Color) -> void:
	var stops := [0.0, 0.3, 0.55, 1.0]
	var tones := [col.darkened(0.1), col.lightened(0.25), col, col.darkened(0.45)]
	for i in 3:
		var a := lerpf(x0, x1, stops[i])
		var b := lerpf(x0, x1, stops[i + 1])
		draw_polygon(PackedVector2Array([Vector2(a, y0), Vector2(b, y0), Vector2(b, y1), Vector2(a, y1)]),
			PackedColorArray([tones[i], tones[i + 1], tones[i + 1], tones[i]]))
