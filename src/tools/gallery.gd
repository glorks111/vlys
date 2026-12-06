extends Node2D
## Görsel kontrol sahnesi: 5 hayatta kalan + tüm zombi türleri, adlarıyla.
## CI ekran görüntüsü için kullanılır; editörde F6 ile de açılabilir.

const ENEMIES := ["runner", "crawler", "bloater", "spitter", "armored", "fatty", "brute", "crusher", "patient_zero"]


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("23262b")
	bg.size = Vector2(1280, 720)
	add_child(bg)

	var x := 130.0
	for id in CharacterDB.IDS:
		var c := CharacterDB.get_character(id)
		var v := UiKit.character_icon(c, 2.1)
		v.position = Vector2(x, 140)
		add_child(v)
		_label(tr(c.name_key), Vector2(x, 225))
		x += 250.0

	x = 75.0
	for id in ENEMIES:
		var data := load("res://data/enemies/%s.tres" % id) as EnemyData
		var holder := Node2D.new()   # görsel kendi y konumunu salınım için kullanır
		holder.position = Vector2(x, 470)
		add_child(holder)
		var v := ZombieVisual.new()
		v.species = data.species
		v.main_color = data.color
		v.radius = clampf(data.radius * 2.0, 34.0, 56.0) * (1.25 if data.behavior == EnemyData.Behavior.BOSS else 1.0)
		v.outline_width = 4.0
		holder.add_child(v)
		_label(tr(data.name_key), Vector2(x, 610))
		x += 141.0


func _label(text: String, pos: Vector2) -> void:
	var l := UiKit.label(text, 22)
	l.position = pos - Vector2(110, 0)
	l.size = Vector2(220, 40)
	add_child(l)
