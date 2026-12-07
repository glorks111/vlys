class_name BossChest
extends Node2D
## Boss Sandığı: boss'un düştüğü yerde parlayarak belirir, kısa süre sonra oyuncuya uçup otomatik toplanır.
## Ödül RunState.boss_chests'te sayılır (dalga arasında BossChestScreen'de ücretsiz epik/efsanevi seçim).

const GOLD := Color("ffcf4a")
const GOLD_DARK := Color("b07a18")
const WOOD := Color("6a3a1e")

var _t: float = 0.0
var _from: Vector2
var _collected: bool = false


static func spawn(at: Vector2, parent: Node) -> void:
	if parent == null:
		return
	var c := BossChest.new()
	c.z_index = 30
	parent.add_child(c)
	c.global_position = at
	c._from = at
	RingFx.spawn(at, 140.0, GOLD)
	Fx.text(at + Vector2(0, -90), TranslationServer.translate("BOSS_CHEST_DROP"), GOLD, true)


func _process(delta: float) -> void:
	_t += delta
	var player := Game.get_player()
	if _t > 1.1 and player:   # oyuncuya uçar
		var k := clampf((_t - 1.1) / 0.55, 0.0, 1.0)
		global_position = _from.lerp(player.global_position, k * k) + Vector2(0, -sin(k * PI) * 90.0)
		if k >= 1.0 and not _collected:
			_collected = true
			Sfx.play(&"level_up", -2.0, 0.9)
			Fx.text(player.global_position + Vector2(0, -110), TranslationServer.translate("BOSS_CHEST_GOT"), GOLD, true)
			RingFx.spawn(player.global_position, 90.0, GOLD)
			queue_free()
	queue_redraw()


func _draw() -> void:
	var pop := minf(_t / 0.35, 1.0)
	var s := (1.0 + 0.25 * sin(pop * PI)) * pop
	var bob := sin(_t * 6.0) * 4.0
	# ışık huzmeleri
	for i in 10:
		var a := _t * 0.8 + TAU * i / 10.0
		var tip := Vector2.from_angle(a) * 95.0 * s
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip.rotated(0.1), tip.rotated(-0.1)]), Color(1.0, 0.85, 0.3, 0.18))
	draw_circle(Vector2.ZERO, 60.0 * s, Color(1.0, 0.8, 0.25, 0.18))
	draw_set_transform(Vector2(0, bob - 8.0), 0.0, Vector2(s, s))
	var ol := Color("1c1418")
	# gövde
	draw_rect(Rect2(-34, -10, 68, 36), ol)
	draw_rect(Rect2(-31, -7, 62, 30), WOOD)
	draw_rect(Rect2(-31, 4, 62, 5), GOLD_DARK)
	# kapak (yarım kubbe)
	var lid := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		lid.append(Vector2(cos(a) * 34.0, -10 + sin(a) * 20.0))
	draw_colored_polygon(lid, ol)
	var lid_in := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		lid_in.append(Vector2(cos(a) * 31.0, -10 + sin(a) * 17.0))
	draw_colored_polygon(lid_in, WOOD.lightened(0.12))
	# altın kuşaklar + kilit
	for x in [-22.0, 22.0]:
		draw_rect(Rect2(x - 4, -28, 8, 54), GOLD)
		draw_rect(Rect2(x - 4, -28, 2.5, 54), GOLD.lightened(0.35))
	draw_rect(Rect2(-9, -14, 18, 18), ol)
	draw_rect(Rect2(-7, -12, 14, 14), GOLD)
	draw_circle(Vector2(0, -6), 2.6, ol)
	# kafatası amblemi
	draw_circle(Vector2(0, 15), 5.0, Color("efe6cc"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
