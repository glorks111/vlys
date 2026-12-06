class_name HarvestAbility
extends CharacterAbility
## Çiftçi: dalga sonunda elindeki malzemenin bir kısmı kadar "hasat" kazanır.

@export var pct: float = 10.0
@export var base_cap: int = 20
@export var cap_per_wave: int = 3


func on_wave_end(player: Player) -> void:
	var gain := mini(int(RunState.materials * pct / 100.0) + 2, base_cap + RunState.wave * cap_per_wave)
	if gain <= 0:
		return
	RunState.add_materials(gain)
	Fx.text(player.global_position + Vector2(0, -80), TranslationServer.translate("ABILITY_HARVEST").format({"n": gain}), Color("e8c84a"), true)
	print("[Vlys] Hasat: +%d malzeme" % gain)
