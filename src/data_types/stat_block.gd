class_name StatBlock
extends Resource
## Bir stat kümesi. Karakter başlangıç statları, eşya bonusları, level-up kazanımları
## hep bu türle ifade edilir; toplanarak oyuncunun nihai statları hesaplanır.
## Değerler "toplanabilir" birimdedir: yüzde statlar için 10 = %10.

@export var max_hp: float = 0.0
@export var hp_regen: float = 0.0
@export var life_steal: float = 0.0        ## %
@export var damage_pct: float = 0.0        ## %
@export var melee_damage: float = 0.0
@export var ranged_damage: float = 0.0
@export var attack_speed_pct: float = 0.0  ## %
@export var crit_chance: float = 0.0       ## %
@export var attack_range: float = 0.0
@export var armor: float = 0.0
@export var dodge: float = 0.0             ## %
@export var move_speed_pct: float = 0.0    ## %
@export var luck: float = 0.0
@export var pickup_range: float = 0.0


func get_stat(key: StringName) -> float:
	return float(get(key))


func set_stat(key: StringName, value: float) -> void:
	set(key, value)


func add_stat(key: StringName, value: float) -> void:
	set(key, get_stat(key) + value)


func add_block(other: StatBlock, multiplier: float = 1.0) -> void:
	if other == null:
		return
	for key in GameConst.STAT_KEYS:
		add_stat(key, other.get_stat(key) * multiplier)


func add_dict(values: Dictionary) -> void:
	for key in values:
		add_stat(StringName(key), float(values[key]))


## Üst sınırı uygulanmış değer (ör. kaçınma en fazla %60)
func get_capped(key: StringName) -> float:
	var v := get_stat(key)
	if GameConst.STAT_CAPS.has(key):
		v = minf(v, GameConst.STAT_CAPS[key])
	return v


func copy() -> StatBlock:
	var b := StatBlock.new()
	b.add_block(self)
	return b


## Sadece sıfır olmayan değerler (kayıt / açıklama için)
func to_dict() -> Dictionary:
	var d := {}
	for key in GameConst.STAT_KEYS:
		var v := get_stat(key)
		if not is_zero_approx(v):
			d[String(key)] = v
	return d


static func from_dict(d: Dictionary) -> StatBlock:
	var b := StatBlock.new()
	b.add_dict(d)
	return b
