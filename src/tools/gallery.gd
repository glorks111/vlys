extends Node2D
## Görsel kontrol sahnesi: oyuncu ve tüm yaratıklar büyük boyutta, adlarıyla.
## CI ekran görüntüsü için kullanılır; editörde F6 ile de açılabilir.

const ENEMIES := ["runner", "splitter", "splitling", "shooter", "tank", "kamikaze", "elite"]


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("7cc48f")
	bg.size = Vector2(1280, 720)
	add_child(bg)

	var hero := AdventurerVisual.new()
	hero.size_scale = 3.2
	hero.position = Vector2(170, 330)
	add_child(hero)
	var hero2 := AdventurerVisual.new()
	hero2.size_scale = 1.25
	hero2.position = Vector2(170, 620)
	add_child(hero2)
	hero2.set_motion(Vector2(1, 0))
	_label("Oyuncu (oyun boyutu)", Vector2(170, 680))

	var x := 470.0
	var y := 130.0
	for id in ENEMIES:
		var data := load("res://data/enemies/%s.tres" % id) as EnemyData
		var holder := Node2D.new()   # görsel kendi y konumunu salınım için kullanır
		holder.position = Vector2(x, y)
		add_child(holder)
		var v := CreatureVisual.new()
		v.species = data.species
		v.main_color = data.color
		v.radius = minf(data.radius * 2.2, 52.0)
		v.outline_width = 4.0
		holder.add_child(v)
		_label(tr(data.name_key), Vector2(x, y + minf(data.radius * 2.2, 52.0) + 40))
		x += 260.0
		if x > 1200.0:
			x = 470.0
			y += 230.0


func _label(text: String, pos: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos - Vector2(130, 0)
	l.size = Vector2(260, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 24)
	add_child(l)
