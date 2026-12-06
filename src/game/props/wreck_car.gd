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
	Events.screen_shake_requested.emit(0.3, 0.2)
	if Game.current:
		MaterialPickup.drop(global_position, 6 + RunState.wave / 2, Enemy.MATERIAL_SCENE, Game.current.pickups_root)
	DangerLog.once("car", "[Vlys] Araba parçalandı")
	z_index = -1
	queue_redraw()


func _draw() -> void:
	var h := HALF
	draw_rect(Rect2(-h.x + 6, -h.y + 10, h.x * 2, h.y * 2), Color(0, 0, 0, 0.4))
	if broken:   # yanık enkaz
		draw_rect(Rect2(-h.x, -h.y, h.x * 2, h.y * 2), Color("1c1a19"))
		draw_rect(Rect2(-h.x + 14, -h.y + 6, h.x * 2 - 28, h.y * 2 - 12), Color("2a2624"))
		for k in 5:
			draw_circle(Vector2(-40 + k * 20, (k % 2) * 10 - 5), 6.0, Color("3a2a20"))
		return
	var col := color.lerp(Color.WHITE, _flash * 0.5)
	var dmg := 1.0 - hits_left / 12.0
	col = col.darkened(dmg * 0.4)
	draw_rect(Rect2(-h.x, -h.y, h.x * 2, h.y * 2), Color("15171a"))
	draw_rect(Rect2(-h.x + 3, -h.y + 3, h.x * 2 - 6, h.y * 2 - 6), col)
	# kaput / bagaj çizgileri ve kabin
	draw_rect(Rect2(-24, -h.y + 6, 50, h.y * 2 - 12), col.darkened(0.25))
	draw_rect(Rect2(-20, -h.y + 9, 18, h.y * 2 - 18), Color("6f8aa0").darkened(dmg * 0.5))
	draw_rect(Rect2(8, -h.y + 9, 14, h.y * 2 - 18), Color("5f7a90").darkened(dmg * 0.5))
	# farlar ve tekerlekler
	draw_rect(Rect2(h.x - 7, -h.y + 5, 4, 9), Color("e8e0b0"))
	draw_rect(Rect2(h.x - 7, h.y - 14, 4, 9), Color("e8e0b0"))
	for wx in [-40.0, 36.0]:
		draw_rect(Rect2(wx, -h.y - 4, 18, 6), Color("0c0c0c"))
		draw_rect(Rect2(wx, h.y - 2, 18, 6), Color("0c0c0c"))
	# pas / kırık cam
	if dmg > 0.3:
		draw_line(Vector2(-18, -10), Vector2(-6, 6), Color(0.9, 0.95, 1.0, 0.6), 1.5)
	if dmg > 0.6:
		draw_circle(Vector2(30, -8), 9.0, Color("7a3a1e"))
