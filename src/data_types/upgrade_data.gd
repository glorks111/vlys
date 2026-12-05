class_name UpgradeData
extends Resource
## Level-up'ta sunulan bir stat yükseltmesi. Miktar nadirliğe göre değişir.

@export var stat: StringName = &"max_hp"
## [sıradan, nadir, epik, efsanevi]
@export var amounts: PackedFloat32Array = PackedFloat32Array([1, 2, 3, 4])
@export var weight: float = 1.0


func amount_for(rarity: int) -> float:
	return amounts[clampi(rarity, 0, amounts.size() - 1)]
