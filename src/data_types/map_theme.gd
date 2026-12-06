class_name MapTheme
extends Resource
## Harita teması: zemin renkleri, çizim stili, sahne nesneleri ve temaya özel zombi ağırlıkları.
## Dosyalar: res://data/maps/<id>.tres  (MapDB)

enum Style { CITY, HOSPITAL, MALL, FOREST, HIGHWAY }

@export var id: StringName = &"city"
@export var name_key: String = ""
@export var desc_key: String = ""
@export var style: Style = Style.CITY
@export var accent: Color = Color("c8a24a")
@export var ground_a: Color = Color("1e2024")
@export var ground_b: Color = Color("26292e")
@export_range(0.0, 1.0) var stain_strength: float = 0.55
@export var barrels: int = 7
@export var cars: int = 5
@export var lights: int = 6
@export var manholes: int = 5
## "weight_<zombi_id>": çarpan (SpawnTable.pick kuralları)
@export var spawn_rules: Dictionary = {}
