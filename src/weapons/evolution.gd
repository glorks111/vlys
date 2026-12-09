class_name Evolution
extends RefCounted
## Silah evrimleri (gizli tarifler): Tier IV silah + belirli eşya -> dalga sonunda evrimleşmiş süper silah.
## Tarifler oyunda yazmaz; bulunan tarif kod defterine kaydedilir (meta["evolutions"]).
## Evrimleşmiş silah: RunState.weapons girdisinde "evo": true. Veri tier IV'ün kopyası + ortak güçlenme + tarife özel etki.

const EVO_COLOR := Color("ffcf4a")

## aile -> [eşya, özel etki]
const RECIPES := {
	"bat": ["battle_drum", "knock"],
	"spiked_bat": ["rabbit_foot", "crit"],
	"machete": ["whetstone", "bleed"],
	"wrench": ["spiked_gloves", "bleed"],
	"chainsaw": ["dragon_heart", "burn"],
	"katana": ["sharp_glasses", "crit"],
	"knife": ["fang_necklace", "bleed"],
	"sword": ["chainmail", "circle"],
	"hammer": ["titan_belt", "knock"],
	"spear": ["eagle_eye", "reach"],
	"axe": ["berserker_mask", "circle"],
	"scythe": ["cursed_skull", "circle"],
	"whip": ["magnet_glove", "reach"],
	"pistol": ["scope", "multi"],
	"revolver": ["lucky_coin", "crit"],
	"dart": ["herbal_tea", "poison"],
	"nailgun": ["tool_kit", "multi"],
	"molotov": ["rotten_heart", "poison"],
	"shotgun": ["gunpowder", "burn"],
	"smg": ["energy_drink", "rapid"],
	"sniper": ["binoculars", "pierce"],
	"rocket": ["war_banner", "blast"],
	"bow": ["feather", "multi"],
	"crossbow": ["clover", "crit"],
	"flamethrower": ["phoenix_feather", "burn"],
	# meslek (imza) silahları
	"cleaver": ["bloody_bag", "bleed"],
	"drill": ["coffee", "rapid"],
	"pitchfork": ["protein_bar", "reach"],
	"skateboard": ["wind_boots", "knock"],
	"ritual_dagger": ["vampire_cape", "crit"],
	"pickaxe": ["leather_vest", "circle"],
	"brass_knuckles": ["adrenaline", "crit"],
	"assault_rifle": ["weapon_belt", "rapid"],
	"grenade_launcher": ["gunpowder", "blast"],
	"slingshot": ["running_shoes", "multi"],
	"syringe_gun": ["vaccine", "poison"],
	"taser": ["magnet", "pierce"],
	"acid_sprayer": ["herbal_tea", "poison"],
	"dynamite": ["shelter_map", "blast"],
	"hunting_rifle": ["eagle_eye", "pierce"],
}

static var _cache: Dictionary = {}


static func has_recipe(family: String) -> bool:
	return RECIPES.has(family)


static func item_for(family: String) -> String:
	return String(RECIPES[family][0]) if RECIPES.has(family) else ""


static func item_name(family: String) -> String:
	var it := ItemDB.get_item(item_for(family))
	return TranslationServer.translate(it.name_key) if it else item_for(family)


## Bildirim metni: "Pala IV + Bileği Taşı = Kanlı Pala"
static func recipe_text(family: String) -> String:
	return "%s IV + %s = %s" % [WeaponDB.name_of(family), item_name(family), name_of(family)]


static func name_of(family: String) -> String:
	return TranslationServer.translate("EVO_" + family.to_upper())


## RunState.weapons girdisinin verisi (evrimleşmişse güçlendirilmiş kopya)
static func data_for(entry: Dictionary) -> WeaponData:
	var family := str(entry.get("family", ""))
	var tier := int(entry.get("tier", 1))
	if not bool(entry.get("evo", false)):
		return WeaponDB.get_weapon(family, tier)
	if _cache.has(family):
		return _cache[family]
	var base := WeaponDB.get_weapon(family, GameConst.MAX_TIER)
	if base == null:
		return null
	var d: WeaponData = base.duplicate()
	d.id = StringName(family + "_evo")
	d.name_key = "EVO_" + family.to_upper()
	d.evolved = true
	d.next_tier = null
	d.effects = base.effects.duplicate()
	# ortak güçlenme
	d.base_damage *= 1.5
	d.cooldown *= 0.85
	d.crit_chance = minf(d.crit_chance + 0.08, 0.9)
	d.attack_range *= 1.1
	d.knockback *= 1.3
	d.price = int(base.price * 1.6)
	d.color = EVO_COLOR
	match String(RECIPES.get(family, ["", ""])[1]):
		"knock":
			d.knockback *= 2.0
			d.base_damage *= 1.15
			var s := SlowEffect.new()
			s.amount = 0.4
			s.duration = 1.2
			d.effects.append(s)
		"crit":
			d.crit_chance = minf(d.crit_chance + 0.2, 0.9)
			d.crit_multiplier += 1.0
		"bleed":
			var b := BleedEffect.new()
			b.dps = d.base_damage * 0.25
			b.duration = 3.0
			d.effects.append(b)
		"burn":
			var f := BurnEffect.new()
			f.dps = d.base_damage * 0.2
			f.duration = 4.0
			d.effects.append(f)
		"poison":
			var p := PoisonEffect.new()
			p.dps = d.base_damage * 0.25
			p.duration = 4.0
			d.effects.append(p)
		"circle":
			d.swing_arc_degrees = 360.0
			d.attack_range *= 1.1
		"reach":
			d.attack_range *= 1.45
			d.pierce += 3
		"multi":
			d.projectile_count += 2
			d.spread_degrees = maxf(d.spread_degrees, 18.0)
			d.pierce += 1
		"rapid":
			d.cooldown *= 0.6
			d.projectile_count += 1
		"pierce":
			d.pierce += 6
			d.crit_chance = minf(d.crit_chance + 0.25, 0.9)
		"blast":
			d.aoe_radius *= 1.7
			d.base_damage *= 1.15
	_cache[family] = d
	return d


## Dalga sonu: tarifi tamamlanan Tier IV silahları evrimleştirir. Dönen: evrimleşen aileler
static func check_run() -> Array:
	var out := []
	for w: Dictionary in RunState.weapons:
		var family := str(w.get("family", ""))
		if bool(w.get("evo", false)) or int(w.get("tier", 1)) < GameConst.MAX_TIER or not has_recipe(family):
			continue
		if int(RunState.items.get(item_for(family), 0)) <= 0:
			continue
		w["evo"] = true
		out.append(family)
		var first := discover(family)
		Achievements.toast(TranslationServer.translate("EVO_NEW") if first else TranslationServer.translate("EVO_DONE"), recipe_text(family))
		print("[Vlys] Silah evrimi: %s -> %s%s" % [family, name_of(family), " | YENİ TARİF" if first else ""])
	if not out.is_empty():
		Events.weapons_changed.emit()
	return out


## Tarifi kod defterine yazar. Dönen: ilk kez mi bulundu
static func discover(family: String) -> bool:
	if not SaveManager.meta.has("evolutions"):
		SaveManager.meta["evolutions"] = {}
	var known: Dictionary = SaveManager.meta["evolutions"]
	if known.has(family):
		return false
	known[family] = true
	SaveManager.save_meta()
	return true


static func is_known(family: String) -> bool:
	return (SaveManager.meta.get("evolutions", {}) as Dictionary).has(family)


static func known_count() -> int:
	return (SaveManager.meta.get("evolutions", {}) as Dictionary).size()
