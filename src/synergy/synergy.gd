class_name Synergy
extends RefCounted
## Sinerji setleri: belirli silah/eşya kombinasyonları tamamlanınca özel güç verir.
##  KUNDAKÇI       molotof + alev makinesi + barut        -> yanan zombiler ölünce patlar
##  KASAPHANE      3 farklı kanatan silah                 -> kanama hasarı ×2
##  ASKERİ TEÇHİZAT 3 farklı ateşli silah                 -> her 10. mermi delip geçer (+3 delme)
##  TAMİRCİ        İngiliz anahtarı + çivi tabancası + takım çantası -> her dalga +1 taret
## Sayımlar silah/eşya listesinin özetiyle önbelleğe alınır (her mermide yeniden hesaplanmaz).

const IDS := ["arsonist", "butchery", "military", "mechanic"]
const NEED := 3
const GUNS := ["pistol", "revolver", "smg", "shotgun", "sniper"]
const COLORS := {"arsonist": Color("ff7a2a"), "butchery": Color("d83a3a"), "military": Color("8ab04a"), "mechanic": Color("4ab0d8")}

static var _key: int = 0
static var _counts: Dictionary = {}
static var _bleed_families: Array = []
static var shot_counter: int = 0
static var _turrets: Array = []
static var test_force: bool = false   ## CI: --synergy-test (tüm setler etkin)


static func counts() -> Dictionary:
	var k := hash(RunState.weapons) ^ hash(RunState.items)
	if k == _key and not _counts.is_empty():
		return _counts
	_key = k
	var fams := {}
	for w in RunState.weapons:
		fams[String(w["family"])] = true
	var has_item := func(id: String) -> bool: return int(RunState.items.get(id, 0)) > 0
	_counts = {
		"arsonist": int(fams.has("molotov")) + int(fams.has("flamethrower")) + int(has_item.call("gunpowder")),
		"butchery": mini(_count_bleed(fams), NEED),
		"military": mini(_count_in(fams, GUNS), NEED),
		"mechanic": int(fams.has("wrench")) + int(fams.has("nailgun")) + int(has_item.call("tool_kit")),
	}
	return _counts


static func count(id: String) -> int:
	return NEED if test_force else int(counts().get(id, 0))


static func is_active(id: String) -> bool:
	return count(id) >= NEED


static func name_key(id: String) -> String:
	return "SYN_" + id.to_upper()


## Silah ailesinin hangi sete katkı verdiği (mağaza kartı için)
static func sets_for_weapon(family: String) -> Array[String]:
	var out: Array[String] = []
	if family in ["molotov", "flamethrower"]:
		out.append("arsonist")
	if family in _bleed_list():
		out.append("butchery")
	if family in GUNS:
		out.append("military")
	if family in ["wrench", "nailgun"]:
		out.append("mechanic")
	return out


static func sets_for_item(id: String) -> Array[String]:
	var out: Array[String] = []
	if id == "gunpowder":
		out.append("arsonist")
	if id == "tool_kit":
		out.append("mechanic")
	return out


static func _count_in(fams: Dictionary, list: Array) -> int:
	var n := 0
	for f in list:
		if fams.has(f):
			n += 1
	return n


static func _bleed_list() -> Array:
	if _bleed_families.is_empty():
		for f in WeaponDB.FAMILIES:
			var d := WeaponDB.get_weapon(f, 1)
			if d == null:
				continue
			for fx in d.effects:
				if fx is BleedEffect:
					_bleed_families.append(f)
					break
	return _bleed_families


static func _count_bleed(fams: Dictionary) -> int:
	return _count_in(fams, _bleed_list())


# ---------------- Etkiler ----------------

## KUNDAKÇI: yanan zombi ölünce patlar
static func on_enemy_died(e: Enemy, burning: bool) -> void:
	if not burning or not is_active("arsonist") or Game.current == null:
		return
	var p := Game.get_player()
	var dmg := (8.0 + RunState.wave * 2.0) * (1.0 + (p.stats.damage_pct / 100.0 if p else 0.0))
	_explode_later.call_deferred(e.global_position, dmg)


static func _explode_later(at: Vector2, dmg: float) -> void:
	if Game.current == null:
		return
	Combat.explode(at, 85.0, dmg, 0.05, 1.5, 4.0, 0.0, [], &"ranged")
	DangerLog.once("syn_arsonist", "[Vlys] Sinerji: Kundakçı patlaması")


## KASAPHANE: kanama çarpanı
static func bleed_multiplier() -> float:
	return 2.0 if is_active("butchery") else 1.0


## ASKERİ TEÇHİZAT: her 10. mermi delici
static func empower_shot(p: Projectile) -> void:
	if not is_active("military"):
		return
	shot_counter += 1
	if shot_counter % 10 == 0:
		p.empower(3)
		DangerLog.once("syn_military", "[Vlys] Sinerji: Askeri delici mermi")


## TAMİRCİ: her dalga başında +1 taret
static func on_wave_start(player: Player) -> void:
	on_wave_end()
	if not is_active("mechanic"):
		return
	var t := Turret.new()
	t.player = player
	t.base_damage = 8.0
	t.ranged_scaling = 0.9
	player.get_parent().add_child(t)
	t.global_position = Game.get_arena().clamp_inside(player.global_position + Vector2(-60, 40), 30.0)
	t.reset_physics_interpolation()
	_turrets.append(t)
	print("[Vlys] Sinerji: Tamirci tareti")


static func on_wave_end() -> void:
	for t in _turrets:
		if is_instance_valid(t):
			t.queue_free()
	_turrets.clear()
