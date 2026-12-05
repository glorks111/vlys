class_name WeaponRing
extends Node2D
## Silahları oyuncunun etrafında halka şeklinde dizer (en fazla 6).
## RunState.weapons listesinden yeniden kurulur.

@export var ring_radius: float = 70.0
@export var center_offset: Vector2 = Vector2(0, 6)

var weapons: Array[Weapon] = []


func rebuild(entries: Array, player: Player) -> void:
	for w in weapons:
		w.queue_free()
	weapons.clear()
	var n := entries.size()
	for i in n:
		var entry: Dictionary = entries[i]
		var data := WeaponDB.get_weapon(str(entry.get("family", "")), int(entry.get("tier", 1)))
		if data == null:
			continue
		var w := Weapon.new()
		w.name = "Weapon%d_%s" % [i, data.id]
		add_child(w)
		w.setup(data, player)
		weapons.append(w)
	_layout()


func _layout() -> void:
	var n := weapons.size()
	for i in n:
		var angle := -PI / 2.0 + TAU * float(i) / float(maxi(n, 1))
		if n == 1:
			angle = 0.0
		var slot := center_offset + Vector2.from_angle(angle) * ring_radius
		weapons[i].slot_position = slot
		weapons[i].position = slot
