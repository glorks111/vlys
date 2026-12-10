@tool
class_name Arena
extends Node2D
## Kapalı hayatta kalma arenası (zombi kıyameti teması). Görseller tamamen prosedürel:
##  - Ground  : asfalt shader'ı (koyu mat tonlar, tane, beton yamaları, yağ/kir lekeleri)
##  - Marks   : soluk yol şeritleri ve yaya geçidi
##  - Detail_*: çatlaklar, çakıl, moloz, kan izi, rögar kapakları, lastik izleri.
##              4x4 parçaya bölünür; ekran dışındaki parçalar çizilmez (görünürlük ayıklaması).
##  - Border_*: arena dışı karanlık zemin + beton bariyerler, paslı metal barikatlar, dikenli tel
## Çizimler bir kez kaydedilir, sonra önbellekten gelir (her karede yeniden hesaplanmaz).
## Çarpışma: dört kenarda görünmez duvar. Arena (0,0) köşesinden size'a kadar uzanır.

const WALL_THICKNESS := 200.0
const CHUNKS := 4
const PREMULT := preload("res://src/core/premult_material.tres")
const SHADER := preload("res://src/game/arena/asphalt.gdshader")

@export var size: Vector2 = Vector2(3200, 2400):   # yatay ekrana uygun: yana geniş
	set(v): size = v; _rebuild_visuals()
@export var detail_seed: int = 1337:
	set(v): detail_seed = v; _rebuild_visuals()

var _visual_root: Node2D
var theme: MapTheme                      ## null = şehir (varsayılan)
var manhole_points: Array[Vector2] = []  ## rögar kapakları (kanalizasyon olayları)
var light_points: Array[Vector2] = []    ## sokak lambaları (elektrik kesintisi)
var free_points: Array[Vector2] = []     ## sahne nesneleri için boş noktalar


## Haritanın temasını uygular (Game, run başında)
func apply_theme(t: MapTheme) -> void:
	theme = t
	_rebuild_visuals()


func style() -> int:
	return theme.style if theme else MapTheme.Style.CITY


func _ready() -> void:
	_rebuild_visuals()
	if not Engine.is_editor_hint():
		_build_walls()


func get_rect() -> Rect2:
	return Rect2(global_position, size)


func get_center() -> Vector2:
	return global_position + size * 0.5


## Noktayı arenanın içine (kenardan margin kadar içeri) sıkıştırır.
func clamp_inside(point: Vector2, margin: float = 0.0) -> Vector2:
	var r := get_rect().grow(-margin)
	return point.clamp(r.position, r.end)


func random_point_inside(rng: RandomNumberGenerator, margin: float = 60.0) -> Vector2:
	var r := get_rect().grow(-margin)
	return Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))


## Kenarlara yakın bir bantta rastgele nokta (düşman doğma noktaları için).
## avoid_point'e min_distance'tan yakın noktalar elenir (oyuncunun dibinde doğmasın).
func random_edge_point(rng: RandomNumberGenerator, avoid_point: Vector2, min_distance: float = 350.0,
		margin: float = 60.0, band: float = 260.0) -> Vector2:
	var r := get_rect().grow(-margin)
	var p := Vector2.ZERO
	for _attempt in 12:
		var side := rng.randi_range(0, 3)
		var t := rng.randf()
		var depth := rng.randf_range(0.0, band)
		match side:
			0: p = Vector2(lerpf(r.position.x, r.end.x, t), r.position.y + depth)  # üst
			1: p = Vector2(lerpf(r.position.x, r.end.x, t), r.end.y - depth)       # alt
			2: p = Vector2(r.position.x + depth, lerpf(r.position.y, r.end.y, t))  # sol
			_: p = Vector2(r.end.x - depth, lerpf(r.position.y, r.end.y, t))       # sağ
		if p.distance_to(avoid_point) >= min_distance:
			return p
	return p


# ---------------- Görsel kurulum ----------------

func _rebuild_visuals() -> void:
	if not is_inside_tree():
		return
	if _visual_root:
		_visual_root.queue_free()
	_visual_root = Node2D.new()
	_visual_root.name = "Visuals"
	_visual_root.show_behind_parent = true
	add_child(_visual_root)

	# Arena dışı karanlık zemin + sınır barikatları (en altta)
	for side in 4:
		var b := Node2D.new()
		b.name = "Border_%d" % side
		b.draw.connect(_draw_border.bind(b, side))
		_visual_root.add_child(b)

	var ground := ColorRect.new()
	ground.name = "Ground"
	ground.size = size
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	if theme:
		mat.set_shader_parameter("color_a", theme.ground_a)
		mat.set_shader_parameter("color_b", theme.ground_b)
		mat.set_shader_parameter("stain_strength", theme.stain_strength)
	match style():
		MapTheme.Style.HOSPITAL:
			mat.set_shader_parameter("tile_size", 80.0)
			mat.set_shader_parameter("checker", 0.1)
		MapTheme.Style.MALL:
			mat.set_shader_parameter("tile_size", 120.0)
			mat.set_shader_parameter("checker", 0.22)
		MapTheme.Style.FOREST:
			mat.set_shader_parameter("grass", 1.0)
	ground.material = mat

	# Performans: zemin shader'ı (piksel başına ~50 gürültü örneği) + işaretler + detaylar (yüzlerce çokgen)
	# bir SubViewport dokusuna BİR KEZ çizilir, sahnede tek sprite olarak görünür. Eskiden zemin her karede
	# ekranın her pikselinde yeniden hesaplanıyordu (yüksek çözünürlüklü telefonlarda GPU'yu en çok yoran şey).
	# Çok büyük haritalarda (doku sınırı) canlı çizime düşer.
	var holder: Node = _visual_root
	if size.x > 4096.0 or size.y > 4096.0:
		_visual_root.add_child(ground)
	else:
		var vp := SubViewport.new()
		vp.name = "DecalBake"
		vp.size = Vector2i(ceili(size.x), ceili(size.y))
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_visual_root.add_child(vp)
		var spr := Sprite2D.new()
		spr.name = "Decals"
		spr.centered = false
		spr.texture = vp.get_texture()
		spr.material = PREMULT
		_visual_root.add_child(spr)
		holder = vp
		vp.add_child(ground)   # en altta: zemin de dokuya bir kez çizilir

	var marks := Node2D.new()
	marks.name = "Marks"
	marks.draw.connect(_draw_marks.bind(marks))
	holder.add_child(marks)

	var chunks := _generate_details()
	for key: Vector2i in chunks:
		var c := Node2D.new()
		c.name = "Detail_%d_%d" % [key.x, key.y]
		c.draw.connect(_draw_details.bind(c, chunks[key]))
		holder.add_child(c)


func _generate_details() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = detail_seed
	var chunk_size := size / CHUNKS
	var chunks := {}
	var add := func(pos: Vector2, item: Dictionary) -> void:
		var key := Vector2i(clampi(int(pos.x / chunk_size.x), 0, CHUNKS - 1), clampi(int(pos.y / chunk_size.y), 0, CHUNKS - 1))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(item)
	var area := size.x * size.y / (2400.0 * 2400.0)
	var st := style()
	var urban := st != MapTheme.Style.FOREST
	manhole_points.clear()
	light_points.clear()
	free_points.clear()
	# Sahne nesneleri (varil, araba) için boş noktalar: merkezden uzak, birbirinden ayrık
	var center := size * 0.5
	for i in 200:
		if free_points.size() >= 40:
			break
		var fp := _rand_point(rng, 180.0)
		if fp.distance_to(center) < 330.0:
			continue
		var ok := true
		for q in free_points:
			if q.distance_to(fp) < 230.0:
				ok = false
				break
		if ok:
			free_points.append(fp)
	# Sokak lambaları (orman: kamp fenerleri)
	var n_lights := theme.lights if theme else 6
	for i in n_lights:
		light_points.append(Vector2(size.x * (0.15 + 0.7 * fmod(i * 0.618 + 0.1, 1.0)), size.y * (0.2 + 0.6 * fmod(i * 0.382 + 0.3, 1.0))))
	# Temaya özel süsler
	match st:
		MapTheme.Style.FOREST:
			for i in int(26 * area):
				var c := _rand_point(rng, 120.0)
				if c.distance_to(center) < 300.0:
					continue
				add.call(c, {"t": "tree", "c": c, "r": rng.randf_range(38.0, 70.0), "s": rng.randi()})
			for i in int(40 * area):
				var c := _rand_point(rng, 30.0)
				add.call(c, {"t": "leaves", "c": c, "s": rng.randi()})
			for i in int(8 * area):
				var c := _rand_point(rng, 100.0)
				add.call(c, {"t": "log", "c": c, "a": rng.randf() * PI, "l": rng.randf_range(70.0, 130.0)})
		MapTheme.Style.HOSPITAL:
			for i in int(14 * area):
				var c := _rand_point(rng, 80.0)
				add.call(c, {"t": "stretcher", "c": c, "a": rng.randf_range(-0.6, 0.6)})
			for i in int(30 * area):
				var c := _rand_point(rng, 30.0)
				add.call(c, {"t": "paper", "c": c, "a": rng.randf() * TAU})
		MapTheme.Style.MALL:
			for i in int(12 * area):
				var c := _rand_point(rng, 80.0)
				add.call(c, {"t": "cart", "c": c, "a": rng.randf() * TAU})
			for i in int(60 * area):
				var c := _rand_point(rng, 20.0)
				add.call(c, {"t": "glass", "pts": _rock_points(rng, c, rng.randf_range(3.0, 7.0), 3)})

	# Su birikintileri (gökyüzü yansımalı)
	if st != MapTheme.Style.MALL:
		for i in int(10 * area):
			var c := _rand_point(rng, 90.0)
			add.call(c, {"t": "puddle", "c": c, "pts": _blob_points(rng, c, rng.randf_range(26.0, 60.0), rng.randf_range(0.45, 0.7)), "s": rng.randi()})
	# Kuru yapraklar (şehirde de rüzgârla savrulmuş)
	if urban:
		for i in int(18 * area):
			var c := _rand_point(rng, 30.0)
			add.call(c, {"t": "leaves", "c": c, "s": rng.randi()})
	# Lastik izleri
	for i in int(8 * area):
		var c := _rand_point(rng, 100.0)
		var r := rng.randf_range(160.0, 380.0)
		var a0 := rng.randf() * TAU
		add.call(c, {"t": "skid", "c": c, "r": r, "a0": a0, "a1": a0 + rng.randf_range(0.5, 1.3)})
	# Kan izleri
	for i in int(14 * area):
		var c := _rand_point(rng, 80.0)
		var drops: Array = []
		for d in 6:
			drops.append([c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(14.0, 42.0), rng.randf_range(2.0, 6.0)])
		add.call(c, {"t": "blood", "c": c, "r": rng.randf_range(10.0, 22.0), "drops": drops})
	# Rögar kapakları (kanalizasyon olayları bu noktaları kullanır)
	var n_manholes := theme.manholes if theme else 5
	for i in int(n_manholes * area):
		var c := _rand_point(rng, 150.0)
		if c.distance_to(center) < 380.0:
			c = center + (c - center).normalized() * 420.0
		manhole_points.append(c)
		add.call(c, {"t": "manhole", "c": c, "grate": not urban})
	# Çatlaklar
	for i in int((95 if st in [MapTheme.Style.CITY, MapTheme.Style.HIGHWAY] else 25) * area):
		var p := _rand_point(rng, 20.0)
		var pts := _crack_points(rng, p, rng.randi_range(5, 9), 14.0, 40.0)
		var branch := PackedVector2Array()
		if rng.randf() < 0.4:
			branch = _crack_points(rng, pts[pts.size() / 2], 3, 10.0, 24.0)
		add.call(p, {"t": "crack", "pts": pts, "branch": branch})
	# Moloz parçaları
	for i in int(32 * area):
		var c := _rand_point(rng, 40.0)
		var v := rng.randf_range(0.34, 0.46)
		add.call(c, {"t": "rubble", "pts": _rock_points(rng, c, rng.randf_range(6.0, 14.0), 6), "col": Color(v, v, v * 0.98)})
	# Çakıl taşları
	for i in int((520 if urban else 260) * area):
		var c := _rand_point(rng, 10.0)
		var v := rng.randf_range(0.2, 0.36)
		add.call(c, {"t": "gravel", "pts": _rock_points(rng, c, rng.randf_range(1.5, 4.0), 5),
				"col": Color(v, v, v + 0.012, rng.randf_range(0.6, 0.95))})
	return chunks


func _rand_point(rng: RandomNumberGenerator, margin: float) -> Vector2:
	return Vector2(rng.randf_range(margin, size.x - margin), rng.randf_range(margin, size.y - margin))


func _crack_points(rng: RandomNumberGenerator, start: Vector2, count: int, min_len: float, max_len: float) -> PackedVector2Array:
	var pts := PackedVector2Array([start])
	var a := rng.randf() * TAU
	var p := start
	for i in count:
		a += rng.randf_range(-0.7, 0.7)
		p += Vector2.from_angle(a) * rng.randf_range(min_len, max_len)
		pts.append(p)
	return pts


## Yumuşak, yatay basık leke şekli (su birikintisi)
func _blob_points(rng: RandomNumberGenerator, c: Vector2, r: float, squash: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 14
	var off := rng.randf() * TAU
	for i in n:
		var a := off + TAU * i / n
		var k := 0.75 + 0.35 * rng.randf()
		pts.append(c + Vector2(cos(a) * r * k, sin(a) * r * k * squash))
	return pts


func _rock_points(rng: RandomNumberGenerator, c: Vector2, r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var off := rng.randf() * TAU
	for i in n:
		pts.append(c + Vector2.from_angle(off + TAU * i / n) * r * rng.randf_range(0.65, 1.15))
	return pts


# ---------------- Çizim ----------------

func _draw_details(ci: Node2D, items: Array) -> void:
	for it: Dictionary in items:
		match it["t"]:
			"skid":
				for off in [-9.0, 9.0]:
					ci.draw_arc(it["c"], it["r"] + off, it["a0"], it["a1"], 24, Color(0.04, 0.04, 0.045, 0.32), 6.0, true)
			"blood":
				ci.draw_circle(it["c"], it["r"], Color(0.24, 0.05, 0.06, 0.5))
				ci.draw_circle(it["c"] + Vector2(it["r"] * 0.4, -it["r"] * 0.2), it["r"] * 0.6, Color(0.2, 0.04, 0.05, 0.45))
				for d in it["drops"]:
					ci.draw_circle(d[0], d[1], Color(0.24, 0.05, 0.06, 0.5))
			"manhole":
				var c: Vector2 = it["c"]
				if it.get("grate", false):   # orman: tahta kuyu kapağı
					ci.draw_circle(c, 30.0, Color(0.06, 0.05, 0.04))
					for k in range(-2, 3):
						ci.draw_rect(Rect2(c.x - 26, c.y + k * 10 - 4, 52, 8), Color(0.32, 0.22, 0.13))
					continue
				ci.draw_circle(c, 28.0, Color(0.07, 0.07, 0.08))
				ci.draw_circle(c, 25.0, Color(0.16, 0.16, 0.17))
				ci.draw_arc(c, 25.0, 0.0, TAU, 28, Color(0.24, 0.24, 0.25), 2.0, true)
				for k in range(-2, 3):
					var y := k * 8.0
					var hw := sqrt(maxf(22.0 * 22.0 - y * y, 0.0))
					ci.draw_line(c + Vector2(-hw, y), c + Vector2(hw, y), Color(0.09, 0.09, 0.1), 2.0)
			"crack":
				var pts: PackedVector2Array = it["pts"]
				ci.draw_polyline(pts, Color(0, 0, 0, 0.18), 6.0, true)       # çatlağın çevresindeki çöküntü gölgesi
				ci.draw_polyline(pts, Color(0.02, 0.02, 0.03, 0.75), 2.4, true)
				var hl := pts.duplicate()
				for k in hl.size():
					hl[k] += Vector2(1.2, 1.2)
				ci.draw_polyline(hl, Color(1, 1, 1, 0.035), 1.2, true)
				var br: PackedVector2Array = it["branch"]
				if br.size() > 1:
					ci.draw_polyline(br, Color(0.04, 0.04, 0.05, 0.5), 1.5, true)
			"rubble":
				var pts: PackedVector2Array = it["pts"]
				var sh := pts.duplicate()
				for k in sh.size():
					sh[k] += Vector2(2.5, 3.0)
				ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
				DrawUtil.fill(ci, pts, it["col"])
				var closed := pts.duplicate()
				closed.append(pts[0])
				ci.draw_polyline(closed, Color(0.12, 0.12, 0.13), 1.5, true)
				ci.draw_line(pts[pts.size() - 1], pts[0], Color(1, 1, 1, 0.2), 1.0)   # üst kenar ışığı
			"gravel":
				var gp: PackedVector2Array = it["pts"]
				ci.draw_colored_polygon(gp, it["col"])
				ci.draw_circle(gp[0].lerp(gp[2], 0.3), 0.6, Color(1, 1, 1, 0.12))
			"puddle":
				_draw_puddle(ci, it)
			"tree":
				_draw_tree(ci, it["c"], it["r"], it["s"])
			"leaves":
				var lr := RandomNumberGenerator.new()
				lr.seed = it["s"]
				for k in 7:
					var lp: Vector2 = it["c"] + Vector2(lr.randf_range(-30, 30), lr.randf_range(-20, 20))
					var la := lr.randf() * TAU
					var ls := lr.randf_range(3.0, 6.0)
					var lc := Color(0.45, 0.3, 0.12, 0.75).lerp(Color(0.35, 0.4, 0.15, 0.75), lr.randf())
					var dir := Vector2.from_angle(la)
					var side := dir.orthogonal()
					var leaf := PackedVector2Array([lp - dir * ls, lp + side * ls * 0.45, lp + dir * ls, lp - side * ls * 0.45])
					ci.draw_colored_polygon(leaf, Color(0, 0, 0, 0.25))   # gölge (hafif kaydırılmış)
					for q in leaf.size():
						leaf[q] -= Vector2(1, 1.5)
					DrawUtil.fill(ci, leaf, lc)
					ci.draw_line(lp - dir * ls - Vector2(1, 1.5), lp + dir * (ls + 2.0) - Vector2(1, 1.5), lc.darkened(0.4), 0.8)
			"log":
				var dir := Vector2.from_angle(it["a"]) * float(it["l"]) * 0.5
				ci.draw_line(it["c"] - dir + Vector2(3, 5), it["c"] + dir + Vector2(3, 5), Color(0, 0, 0, 0.35), 22.0)
				ci.draw_line(it["c"] - dir, it["c"] + dir, Color(0.3, 0.2, 0.12), 20.0)
				ci.draw_line(it["c"] - dir, it["c"] + dir, Color(0.4, 0.28, 0.16), 10.0)
				ci.draw_circle(it["c"] + dir, 10.0, Color(0.55, 0.42, 0.26))
				ci.draw_arc(it["c"] + dir, 6.0, 0.0, TAU, 12, Color(0.35, 0.25, 0.15), 1.5)
			"stretcher":
				ci.draw_set_transform(it["c"], it["a"])
				ci.draw_rect(Rect2(-44 + 3, -16 + 5, 88, 32), Color(0, 0, 0, 0.35))
				ci.draw_rect(Rect2(-44, -16, 88, 32), Color(0.55, 0.57, 0.6))
				ci.draw_rect(Rect2(-40, -12, 80, 24), Color(0.75, 0.78, 0.8))
				ci.draw_rect(Rect2(-10, -12, 30, 24), Color(0.5, 0.1, 0.1, 0.55))
				ci.draw_set_transform(Vector2.ZERO, 0.0)
			"paper":
				ci.draw_set_transform(it["c"], it["a"])
				ci.draw_rect(Rect2(-7, -9, 14, 18), Color(0.85, 0.85, 0.8, 0.4))
				ci.draw_set_transform(Vector2.ZERO, 0.0)
			"cart":
				ci.draw_set_transform(it["c"], it["a"])
				ci.draw_rect(Rect2(-22 + 3, -15 + 4, 44, 30), Color(0, 0, 0, 0.3))
				ci.draw_rect(Rect2(-22, -15, 44, 30), Color(0.55, 0.58, 0.62), false, 3.0)
				for gx in range(-14, 22, 8):
					ci.draw_line(Vector2(gx, -15), Vector2(gx, 15), Color(0.5, 0.52, 0.56), 1.2)
				ci.draw_line(Vector2(-26, -15), Vector2(-26, 15), Color(0.8, 0.2, 0.2), 4.0)
				ci.draw_set_transform(Vector2.ZERO, 0.0)
			"glass":
				ci.draw_colored_polygon(it["pts"], Color(0.7, 0.85, 0.95, 0.35))


## Su birikintisi: ıslak koyu kenar, koyu su, gökyüzü yansıması ve parıltı
func _draw_puddle(ci: Node2D, it: Dictionary) -> void:
	var pts: PackedVector2Array = it["pts"]
	var c: Vector2 = it["c"]
	var wet := PackedVector2Array()
	for p in pts:
		wet.append(c + (p - c) * 1.18)
	ci.draw_colored_polygon(wet, Color(0, 0, 0, 0.22))
	ci.draw_colored_polygon(pts, Color(0.07, 0.085, 0.11, 0.85))
	# Gökyüzü yansıması: üst kısımda açık mavimsi şerit (içe küçültülmüş)
	var refl := PackedVector2Array()
	for p in pts:
		var q := c + (p - c) * 0.8
		refl.append(Vector2(q.x, minf(q.y, c.y + 2.0)))
	ci.draw_colored_polygon(refl, Color(0.42, 0.5, 0.62, 0.16))
	# Parıltı çizgileri + ince halka
	var r := (pts[0] - c).length()
	ci.draw_line(c + Vector2(-r * 0.45, -r * 0.12), c + Vector2(-r * 0.05, -r * 0.2), Color(1, 1, 1, 0.35), 1.6, true)
	ci.draw_line(c + Vector2(r * 0.1, -r * 0.05), c + Vector2(r * 0.3, -r * 0.09), Color(1, 1, 1, 0.22), 1.2, true)
	ci.draw_arc(c + Vector2(r * 0.2, r * 0.05), r * 0.18, 0.0, TAU, 14, Color(1, 1, 1, 0.08), 1.0, true)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, Color(1, 1, 1, 0.06), 1.2, true)


func _draw_tree(ci: Node2D, c: Vector2, r: float, sd: int) -> void:
	var tr_ := RandomNumberGenerator.new()
	tr_.seed = sd
	ci.draw_circle(c + Vector2(r * 0.25, r * 0.35), r * 1.05, Color(0, 0, 0, 0.35))
	ci.draw_circle(c + Vector2(0, r * 0.25), r * 0.18, Color(0.25, 0.17, 0.1))
	var base := Color(0.12, 0.2, 0.09).lerp(Color(0.18, 0.26, 0.1), tr_.randf())
	for k in 6:
		var off := Vector2.from_angle(TAU * k / 6.0 + tr_.randf()) * r * 0.45
		ci.draw_circle(c + off, r * tr_.randf_range(0.5, 0.65), base.darkened(0.15))
	ci.draw_circle(c, r * 0.7, base)
	ci.draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.35, base.lightened(0.12))


## Temaya göre zemin işaretleri
func _draw_marks(ci: Node2D) -> void:
	match style():
		MapTheme.Style.HOSPITAL:
			_draw_marks_hospital(ci)
			return
		MapTheme.Style.MALL:
			_draw_marks_mall(ci)
			return
		MapTheme.Style.FOREST:
			_draw_marks_forest(ci)
			return
		MapTheme.Style.HIGHWAY:
			_draw_marks_highway(ci)
			return
	_draw_marks_city(ci)


## Hastane: helikopter pisti (H), ambulans park alanları, kırmızı yön çizgileri
func _draw_marks_hospital(ci: Node2D) -> void:
	var c := Vector2(size.x * 0.68, size.y * 0.32)
	ci.draw_circle(c, 210.0, Color(0.85, 0.85, 0.85, 0.08))
	ci.draw_arc(c, 200.0, 0.0, TAU, 64, Color(0.95, 0.85, 0.3, 0.3), 10.0)
	var w := Color(0.9, 0.9, 0.9, 0.28)
	ci.draw_rect(Rect2(c + Vector2(-70, -90), Vector2(30, 180)), w)
	ci.draw_rect(Rect2(c + Vector2(40, -90), Vector2(30, 180)), w)
	ci.draw_rect(Rect2(c + Vector2(-40, -15), Vector2(80, 30)), w)
	# kırmızı haç
	var rc := Vector2(size.x * 0.25, size.y * 0.7)
	var red := Color(0.8, 0.15, 0.15, 0.3)
	ci.draw_rect(Rect2(rc + Vector2(-30, -90), Vector2(60, 180)), red)
	ci.draw_rect(Rect2(rc + Vector2(-90, -30), Vector2(180, 60)), red)
	# ambulans park yerleri
	for k in 7:
		var x := size.x * 0.12 + k * 120.0
		ci.draw_line(Vector2(x, size.y * 0.12), Vector2(x, size.y * 0.12 + 200.0), Color(0.9, 0.9, 0.9, 0.18), 6.0)
	ci.draw_line(Vector2(0, size.y * 0.52), Vector2(size.x, size.y * 0.52), Color(0.8, 0.2, 0.2, 0.18), 12.0)
	ci.draw_line(Vector2(size.x * 0.45, 0), Vector2(size.x * 0.45, size.y), Color(0.2, 0.5, 0.8, 0.15), 12.0)


## AVM: otopark çizgileri, mağaza vitrin şeritleri
func _draw_marks_mall(ci: Node2D) -> void:
	var w := Color(0.95, 0.95, 0.9, 0.16)
	for row in 2:
		var y := size.y * (0.22 + row * 0.5)
		ci.draw_line(Vector2(size.x * 0.08, y), Vector2(size.x * 0.92, y), Color(0.95, 0.8, 0.3, 0.2), 6.0)
		var x := size.x * 0.08
		while x < size.x * 0.92:
			ci.draw_line(Vector2(x, y - 150), Vector2(x, y), w, 5.0)
			ci.draw_line(Vector2(x, y), Vector2(x, y + 150), w, 5.0)
			x += 110.0
	# vitrin şeritleri (üst ve alt kenar)
	for k in 9:
		var col := Color.from_hsv(fmod(k * 0.13, 1.0), 0.6, 0.8, 0.12)
		ci.draw_rect(Rect2(k * size.x / 9.0 + 10, 10, size.x / 9.0 - 20, 60), col)
		ci.draw_rect(Rect2(k * size.x / 9.0 + 10, size.y - 70, size.x / 9.0 - 20, 60), col)


## Orman kampı: kıvrımlı toprak patika + kamp ateşi çevresi
func _draw_marks_forest(ci: Node2D) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		pts.append(Vector2(t * size.x, size.y * (0.5 + 0.18 * sin(t * 5.0)) ))
	ci.draw_polyline(pts, Color(0.22, 0.16, 0.1, 0.55), 120.0, true)
	ci.draw_polyline(pts, Color(0.27, 0.2, 0.13, 0.4), 70.0, true)
	var c := size * 0.5
	ci.draw_circle(c, 120.0, Color(0.2, 0.15, 0.1, 0.5))
	for k in 10:
		var p := c + Vector2.from_angle(TAU * k / 10.0) * 40.0
		ci.draw_circle(p, 10.0, Color(0.35, 0.33, 0.3))
	ci.draw_circle(c, 26.0, Color(0.1, 0.07, 0.05))


## Otoyol köprüsü: çok şeritli yatay otoyol, beton orta refüj
func _draw_marks_highway(ci: Node2D) -> void:
	var white := Color(0.9, 0.9, 0.85, 0.2)
	var yellow := Color(0.85, 0.7, 0.25, 0.3)
	var top := size.y * 0.12
	var bottom := size.y * 0.88
	ci.draw_line(Vector2(0, top), Vector2(size.x, top), yellow, 10.0)
	ci.draw_line(Vector2(0, bottom), Vector2(size.x, bottom), yellow, 10.0)
	var mid := size.y * 0.5
	ci.draw_rect(Rect2(0, mid - 22, size.x, 44), Color(0.3, 0.3, 0.3, 0.55))
	ci.draw_rect(Rect2(0, mid - 22, size.x, 8), Color(0.45, 0.45, 0.44, 0.5))
	for lane in [1, 2, 4, 5]:
		var y := lerpf(top, bottom, lane / 6.0)
		var x := 0.0
		while x < size.x:
			ci.draw_line(Vector2(x, y), Vector2(x + 90, y), white, 7.0)
			x += 200.0
	# köprü bağlantı derzleri
	var jx := 400.0
	while jx < size.x:
		ci.draw_line(Vector2(jx, top), Vector2(jx, bottom), Color(0.05, 0.05, 0.06, 0.5), 5.0)
		jx += 800.0


## Şehir: soluk yol şeritleri: yatay ve dikey bir yol, kesişimde yaya geçidi
func _draw_marks_city(ci: Node2D) -> void:
	var yellow := Color(0.78, 0.66, 0.3, 0.2)
	var white := Color(0.85, 0.85, 0.8, 0.1)
	var road_y := size.y * 0.38
	var road_x := size.x * 0.64
	var rng := RandomNumberGenerator.new()
	rng.seed = detail_seed + 7
	# Yatay yol: kesikli orta şerit + kenar çizgileri
	var x := 0.0
	while x < size.x:
		if rng.randf() > 0.15 and absf(x - road_x) > 200.0:   # yer yer silinmiş
			ci.draw_line(Vector2(x, road_y), Vector2(minf(x + 80.0 * rng.randf_range(0.6, 1.0), size.x), road_y), yellow, 9.0)
		x += 150.0
	for off in [-190.0, 190.0]:
		ci.draw_line(Vector2(0, road_y + off), Vector2(road_x - 200.0, road_y + off), white, 6.0)
		ci.draw_line(Vector2(road_x + 200.0, road_y + off), Vector2(size.x, road_y + off), white, 6.0)
	# Dikey yol
	var y := 0.0
	while y < size.y:
		if rng.randf() > 0.15 and absf(y - road_y) > 200.0:
			ci.draw_line(Vector2(road_x, y), Vector2(road_x, minf(y + 80.0 * rng.randf_range(0.6, 1.0), size.y)), yellow, 9.0)
		y += 150.0
	for off in [-190.0, 190.0]:
		ci.draw_line(Vector2(road_x + off, 0), Vector2(road_x + off, road_y - 200.0), white, 6.0)
		ci.draw_line(Vector2(road_x + off, road_y + 200.0), Vector2(road_x + off, size.y), white, 6.0)
	# Yaya geçitleri (kesişimin dört yanı)
	for k in 9:
		var t := -160.0 + k * 40.0
		if rng.randf() > 0.2:
			ci.draw_rect(Rect2(road_x - 280.0, road_y + t - 10.0, 60.0, 20.0).abs(), white)
		if rng.randf() > 0.2:
			ci.draw_rect(Rect2(road_x + t - 10.0, road_y - 280.0, 20.0, 60.0), white)
		if rng.randf() > 0.2:
			ci.draw_rect(Rect2(road_x + 220.0, road_y + t - 10.0, 60.0, 20.0), white)
		if rng.randf() > 0.2:
			ci.draw_rect(Rect2(road_x + t - 10.0, road_y + 220.0, 20.0, 60.0), white)


## Bir kenarın sınırı. Yerel çerçeve: x kenar boyunca (0..uzunluk), -y arena dışına doğru.
func _draw_border(ci: Node2D, side: int) -> void:
	var length := size.x if side % 2 == 0 else size.y
	match side:
		0: ci.draw_set_transform(Vector2.ZERO, 0.0)                     # üst
		1: ci.draw_set_transform(Vector2(size.x, 0), PI / 2.0)          # sağ
		2: ci.draw_set_transform(size, PI)                              # alt
		_: ci.draw_set_transform(Vector2(0, size.y), -PI / 2.0)         # sol
	var rng := RandomNumberGenerator.new()
	rng.seed = detail_seed + 100 + side
	# Arena dışı karanlık zemin (köşeleri de kapatacak kadar geniş)
	ci.draw_rect(Rect2(-420, -420, length + 420, 420), Color("121316"))
	# Kaldırım kenar taşları: açık üst yüz, derz çizgileri, alt gölge
	ci.draw_rect(Rect2(0, -8, length, 8), Color("3a3c41"))
	ci.draw_rect(Rect2(0, -8, length, 2.5), Color("55585e"))
	ci.draw_rect(Rect2(0, 0, length, 5), Color(0, 0, 0, 0.3))
	var kx := 0.0
	while kx < length:
		ci.draw_line(Vector2(kx, -8), Vector2(kx, 0), Color("1e1f23"), 1.5)
		kx += 46.0
	# Bariyer dizisi: beton blok / paslı metal barikat
	var x := 0.0
	var i := 0
	while x < length:
		var w := minf(150.0, length - x)
		var kind := rng.randi_range(0, 2)
		if i % 4 == 0 or w < 150.0 or kind == 0:
			_draw_concrete(ci, Rect2(x + 2, -46, w - 4, 38), rng)
		elif kind == 1:
			_draw_rusty(ci, Rect2(x + 2, -48, w - 4, 40), rng)
		else:
			_draw_wooden(ci, Rect2(x + 2, -46, w - 4, 38), rng)
		x += 150.0
		i += 1
	# Dikenli tel (bobin) bariyerlerin üstünde
	var wire := Color(0.55, 0.56, 0.58, 0.9)
	ci.draw_line(Vector2(0, -50), Vector2(length, -50), Color(0.35, 0.36, 0.38), 1.6)
	var cx := 9.0
	while cx < length:
		ci.draw_arc(Vector2(cx, -52), 9.0, 0.0, TAU, 10, wire, 1.4)
		ci.draw_line(Vector2(cx + 7, -56), Vector2(cx + 11, -48), wire, 1.2)   # diken
		cx += 18.0
	ci.draw_set_transform(Vector2.ZERO, 0.0)


## Dikey gradyanlı dikdörtgen (üst açık, alt koyu)
func _grad_rect(ci: Node2D, r: Rect2, col: Color, top_light: float = 0.18, bottom_dark: float = 0.3) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([col.lightened(top_light), col.lightened(top_light), col.darkened(bottom_dark), col.darkened(bottom_dark)]))


func _soft_rect_shadow(ci: Node2D, r: Rect2) -> void:
	for k in 3:
		var g := 3.0 * float(2 - k)
		ci.draw_rect(Rect2(r.position + Vector2(3, 6) - Vector2(g, g), r.size + Vector2(g, g) * 2.0), Color(0, 0, 0, 0.14))


func _draw_concrete(ci: Node2D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var base := Color(0.42, 0.42, 0.41).darkened(rng.randf_range(0.0, 0.15))
	_soft_rect_shadow(ci, r)
	ci.draw_colored_polygon(DrawUtil.rounded_rect_points(r.grow(1.5), 5.0), Color(0.1, 0.1, 0.11))
	_grad_rect(ci, r, base, 0.08, 0.32)
	# Pahlı üst yüz (Jersey bariyer): açık yüz + ışık çizgisi
	var top := Rect2(r.position + Vector2(5, 3), Vector2(r.size.x - 10, 10))
	_grad_rect(ci, top, base.lightened(0.16), 0.12, 0.05)
	ci.draw_line(top.position + Vector2(2, 1), Vector2(top.end.x - 2, top.position.y + 1), Color(1, 1, 1, 0.3), 1.4)
	ci.draw_line(Vector2(r.position.x + 3, top.end.y + 1), Vector2(r.end.x - 3, top.end.y + 1), base.darkened(0.35), 1.5)
	# Beton dokusu: gözenekler
	for k in 14:
		var p := Vector2(rng.randf_range(r.position.x + 6, r.end.x - 6), rng.randf_range(r.position.y + 15, r.end.y - 5))
		ci.draw_circle(p, rng.randf_range(0.6, 1.5), Color(0, 0, 0, 0.22))
	# Soluk uyarı şeritleri
	var sx := r.position.x + 12.0
	while sx < r.end.x - 18.0:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(sx, r.end.y - 4), Vector2(sx + 10, r.end.y - 4),
			Vector2(sx + 18, r.end.y - 14), Vector2(sx + 8, r.end.y - 14)]), Color(0.8, 0.62, 0.18, 0.45))
		sx += 26.0
	# Kırık köşe (içi koyu, kenarı açık)
	if rng.randf() < 0.6:
		var cx := r.position.x if rng.randf() < 0.5 else r.end.x
		var d := 1.0 if cx == r.position.x else -1.0
		var chip := PackedVector2Array([Vector2(cx, r.position.y + 2), Vector2(cx + d * 12, r.position.y + 2), Vector2(cx + d * 6, r.position.y + 9), Vector2(cx, r.position.y + 12)])
		ci.draw_colored_polygon(chip, Color("121316"))
		ci.draw_polyline(PackedVector2Array([chip[1], chip[2], chip[3]]), base.lightened(0.25), 1.2)
	# Çatlak: koyu çizgi + alt kenarında ışık
	var cp := Vector2(rng.randf_range(r.position.x + 15, r.end.x - 15), r.position.y + 14)
	var crack := PackedVector2Array([cp, cp + Vector2(5, 8), cp + Vector2(2, 15), cp + Vector2(8, 22)])
	ci.draw_polyline(crack, Color(0.1, 0.1, 0.1, 0.85), 1.6)
	for k in crack.size():
		crack[k] += Vector2(1, 1)
	ci.draw_polyline(crack, Color(1, 1, 1, 0.12), 1.0)
	# Taşıma halkaları
	for hx in [r.position.x + r.size.x * 0.3, r.position.x + r.size.x * 0.7]:
		ci.draw_arc(Vector2(hx, r.position.y + 2), 3.5, PI, TAU, 8, Color("3a3c40"), 2.0)


func _draw_rusty(ci: Node2D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var rust := Color("6e3d22").lerp(Color("8a4b2a"), rng.randf())
	_soft_rect_shadow(ci, r)
	_grad_rect(ci, r, rust, 0.12, 0.3)
	# Oluklu sac: her olukta ışık + gölge
	var x := r.position.x + 6.0
	while x < r.end.x - 2.0:
		ci.draw_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - 2), rust.darkened(0.38), 2.5)
		ci.draw_line(Vector2(x + 2.5, r.position.y + 2), Vector2(x + 2.5, r.end.y - 2), Color(rust.lightened(0.3), 0.55), 1.2)
		x += 10.0
	# Yatay metal şeritler
	for y in [r.position.y + 7.0, r.end.y - 11.0]:
		_grad_rect(ci, Rect2(r.position.x + 1, y, r.size.x - 2, 5), Color("4a4c50"), 0.25, 0.25)
		var bx := r.position.x + 14.0
		while bx < r.end.x - 10.0:
			ci.draw_circle(Vector2(bx, y + 2.5), 1.3, Color("a8acb2"))
			bx += 22.0
	# Pas lekeleri + akıntı
	for k in 3:
		var c := Vector2(rng.randf_range(r.position.x + 10, r.end.x - 10), rng.randf_range(r.position.y + 8, r.end.y - 8))
		var rr := rng.randf_range(4.0, 9.0)
		ci.draw_colored_polygon(DrawUtil.ellipse_points(c, rr, rr * 0.8, 10), Color("a8602e", 0.65))
		ci.draw_line(c + Vector2(0, rr * 0.6), c + Vector2(0.5, rr * 0.6 + rng.randf_range(5, 10)), Color("8a4a20", 0.6), 1.5)
	# Kıvrık / yırtık köşe
	var tc := Vector2(r.end.x - 4, r.position.y)
	ci.draw_colored_polygon(PackedVector2Array([tc, tc + Vector2(-12, 0), tc + Vector2(0, 10)]), Color("121316"))
	ci.draw_colored_polygon(PackedVector2Array([tc + Vector2(-12, 0), tc + Vector2(-3, 9), tc + Vector2(0, 10)]), rust.lightened(0.15))
	# Direkler ve cıvatalar
	for px in [r.position.x + 4.0, r.end.x - 10.0]:
		var post := Rect2(px, r.position.y - 4, 6, r.size.y + 6)
		ci.draw_polygon(PackedVector2Array([post.position, Vector2(post.end.x, post.position.y), post.end, Vector2(post.position.x, post.end.y)]),
			PackedColorArray([Color("5a5c62"), Color("2a2c30"), Color("2a2c30"), Color("5a5c62")]))
		ci.draw_circle(Vector2(px + 3, r.position.y + 6), 1.8, Color("b8bcc2"))
		ci.draw_circle(Vector2(px + 3, r.end.y - 6), 1.8, Color("b8bcc2"))
	ci.draw_rect(r, Color(0.12, 0.07, 0.04), false, 2.0)


## Ahşap barikat: tahta dokusu, çivili çapraz tahta, kırık uçlar
func _draw_wooden(ci: Node2D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var wood := Color("7a5634").lerp(Color("8f6a40"), rng.randf())
	_soft_rect_shadow(ci, r)
	var planks := 4
	var ph := r.size.y / planks
	for k in planks:
		var pr := Rect2(r.position.x + rng.randf_range(-3, 3), r.position.y + k * ph, r.size.x + rng.randf_range(-4, 4), ph - 1.5)
		var tone := wood.darkened(rng.randf_range(0.0, 0.18))
		ci.draw_rect(pr.grow(1.2), Color("2a1a0e"))
		_grad_rect(ci, pr, tone, 0.18, 0.25)
		# Damar çizgileri ve budak
		for g in 3:
			var gy := pr.position.y + rng.randf_range(2, pr.size.y - 2)
			var gx := pr.position.x + rng.randf_range(4, pr.size.x * 0.5)
			ci.draw_line(Vector2(gx, gy), Vector2(gx + rng.randf_range(20, 50), gy + rng.randf_range(-1, 1)), Color(0.25, 0.15, 0.07, 0.5), 1.0)
		var knot := Vector2(pr.position.x + rng.randf_range(10, pr.size.x - 10), pr.get_center().y)
		ci.draw_colored_polygon(DrawUtil.ellipse_points(knot, 3.0, 1.8, 8), Color(0.3, 0.18, 0.08, 0.7))
		# Kırık uç (çentikli)
		if rng.randf() < 0.4:
			var ex := pr.end.x
			ci.draw_colored_polygon(PackedVector2Array([Vector2(ex - 8, pr.position.y), Vector2(ex + 1, pr.position.y),
				Vector2(ex + 1, pr.end.y), Vector2(ex - 4, pr.get_center().y)]), Color("121316"))
		ci.draw_line(pr.position + Vector2(1, 1), Vector2(pr.end.x - 1, pr.position.y + 1), Color(1, 1, 1, 0.18), 1.0)
	# Çapraz destek tahtası + çiviler
	var a := r.position + Vector2(10, 4)
	var b := r.end - Vector2(10, 4)
	ci.draw_line(a, b, Color("2a1a0e"), 11.0)
	ci.draw_line(a, b, wood.darkened(0.08), 8.0)
	ci.draw_line(a + Vector2(0, -2), b + Vector2(0, -2), Color(1, 1, 1, 0.14), 1.5)
	for t in [0.1, 0.5, 0.9]:
		var n := a.lerp(b, t)
		ci.draw_circle(n, 1.8, Color("3a3c40"))
		ci.draw_circle(n + Vector2(-0.5, -0.5), 0.7, Color(0.85, 0.85, 0.9))


func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "Walls"
	body.collision_layer = GameConst.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	var t := WALL_THICKNESS
	var rects := [
		Rect2(-t, -t, size.x + t * 2.0, t),  # üst
		Rect2(-t, size.y, size.x + t * 2.0, t),  # alt
		Rect2(-t, 0, t, size.y),  # sol
		Rect2(size.x, 0, t, size.y),  # sağ
	]
	for r: Rect2 in rects:
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var cs := CollisionShape2D.new()
		cs.shape = shape
		cs.position = r.get_center()
		body.add_child(cs)
