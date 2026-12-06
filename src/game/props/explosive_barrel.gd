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
		p.take_damage(maxf(2.0, p.max_hp * 0.12))
	Events.screen_shake_requested.emit(0.45, 0.3)
	DangerLog.once("barrel", "[Vlys] Varil patladı")
	queue_free()
	MapProp.hit_circle(at, BLAST_RADIUS)   # zincirleme


func _draw() -> void:
	var lit := _fuse >= 0.0 and fmod(_fuse * 20.0, 2.0) < 1.0
	draw_set_transform(Vector2(4, 10), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	var red := Color("b3261e").lerp(Color.WHITE, _flash * 0.6)
	if lit:
		red = Color("ffdd55")
	draw_rect(Rect2(-18, -40, 36, 46), Color("2a1210"))
	draw_rect(Rect2(-16, -38, 32, 42), red)
	for y in [-30.0, -12.0]:
		draw_rect(Rect2(-17, y, 34, 4), red.darkened(0.35))
	draw_circle(Vector2(0, -38), 16.0, red.lightened(0.1))
	draw_arc(Vector2(0, -38), 16.0, 0.0, TAU, 20, Color("2a1210"), 2.0)
	# tehlike işareti (sarı üçgen)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -26), Vector2(-9, -10), Vector2(9, -10)]), Color("f2c230"))
	draw_line(Vector2(0, -22), Vector2(0, -15), Color("1a1010"), 2.0)
	if hits_left < 2 and not broken:
		draw_line(Vector2(-10, -34), Vector2(4, -20), Color(0.1, 0.05, 0.05), 2.0)
