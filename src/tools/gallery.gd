extends Node2D
## Görsel kontrol sahnesi: 5 hayatta kalan + tüm zombi türleri, adlarıyla.
## CI ekran görüntüsü için kullanılır; editörde F6 ile de açılabilir.

const ENEMIES := ["runner", "crawler", "bloater", "spitter", "armored", "fatty", "brute",
	"screamer", "riot", "digger", "leech", "ghost", "dog",
	"boss_tanker", "boss_bile", "boss_butcher", "boss_mother", "boss_apex",
	"boss_hive", "boss_shade", "boss_rottank"]


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("23262b")
	bg.size = Vector2(1280, 720)
	add_child(bg)

	var n_chars := CharacterDB.IDS.size()
	var step := minf(250.0, 1240.0 / n_chars)
	var x := 640.0 - step * (n_chars - 1) * 0.5
	for id in CharacterDB.IDS:
		var c := CharacterDB.get_character(id)
		var v := UiKit.character_icon(c, 1.6 if n_chars > 6 else 2.1)
		v.position = Vector2(x, 110)
		add_child(v)
		_label(tr(c.name_key), Vector2(x, 175), 18)
		x += step

	for i in ENEMIES.size():
		var id: String = ENEMIES[i]
		var row := i / 11
		x = 80.0 + (i % 11) * 112.0
		var data := load("res://data/enemies/%s.tres" % id) as EnemyData
		var holder := Node2D.new()   # görsel kendi y konumunu salınım için kullanır
		holder.position = Vector2(x, 320 + row * 215)
		add_child(holder)
		var v := ZombieVisual.new()
		v.species = data.species
		v.main_color = data.color
		v.radius = clampf(data.radius * 1.7, 28.0, 46.0) * (0.95 if data.behavior == EnemyData.Behavior.BOSS else 1.0)
		v.outline_width = 4.0
		holder.add_child(v)
		_label(tr(data.name_key), Vector2(x, 320 + row * 215 + 78), 16)


func _label(text: String, pos: Vector2, size: int = 22) -> void:
	var l := UiKit.label(text, size)
	l.position = pos - Vector2(110, 0)
	l.size = Vector2(220, 40)
	add_child(l)
