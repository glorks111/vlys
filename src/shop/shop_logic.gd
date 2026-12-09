class_name ShopLogic
extends RefCounted
## Mağaza kuralları (UI'dan bağımsız; --auto test de bunu kullanır).
## Teklif: {"type": "weapon", "family": "pistol", "tier": 1, "price": 22, "locked": false}
##         {"type": "item", "id": "clover", "price": 15, "locked": false}

const CONFIG_PATH := "res://data/shop/shop_config.tres"

static var _config: ShopConfig


static func config() -> ShopConfig:
	if _config == null:
		_config = load(CONFIG_PATH) as ShopConfig
	return _config


static func _luck() -> float:
	var p := Game.get_player()
	return p.stats.luck if p else 0.0


## Kilitli teklifleri koruyarak boş yerleri doldurur.
static func refill(offers: Array) -> Array:
	var cfg := config()
	var kept: Array = []
	for o in offers:
		if o.get("locked", false):
			kept.append(o)
	var out := kept.duplicate()
	var need := cfg.slot_count + RunState.item_tag_count("shop_slot") - out.size()   # Sığınak Haritası
	var weapons_now := 0
	for o in out:
		if o["type"] == "weapon":
			weapons_now += 1
	for i in need:
		var force_weapon := weapons_now < cfg.min_weapon_offers and (need - i) <= (cfg.min_weapon_offers - weapons_now)
		var o := {}
		if force_weapon or RunState.rng.randf() < cfg.weapon_chance:
			o = _roll_weapon()
		if o.is_empty():
			o = _roll_item()
		if o.is_empty():
			o = _roll_weapon()
		if o.is_empty():
			continue
		if o["type"] == "weapon":
			weapons_now += 1
		out.append(o)
	return out


static func _roll_weapon() -> Dictionary:
	var families := WeaponDB.families_for(RunState.get_character())
	if families.is_empty():
		return {}
	# Sahip olunan aileler biraz daha sık gelsin (birleştirme için)
	var owned := []
	for w in RunState.weapons:
		if w["family"] in families:
			owned.append(w["family"])
	var family: String = owned.pick_random() if (not owned.is_empty() and RunState.rng.randf() < 0.35) else _pick_family(families)
	var tier := clampi(config().roll_rarity(RunState.wave, _luck(), RunState.rng) + 1, 1, GameConst.MAX_TIER)
	var data := WeaponDB.get_weapon(family, tier)
	if data == null:
		return {}
	return {"type": "weapon", "family": family, "tier": tier, "price": scaled_price(data.price), "locked": false}


## Rastgele aile; %35 ihtimalle karakterin imza / meslek silahlarından biri (build kurmak kolaylaşsın)
static func _pick_family(families: Array) -> String:
	var pref := []
	for f in WeaponDB.preferred_for(RunState.get_character()):
		if f in families:
			pref.append(f)
	if not pref.is_empty() and RunState.rng.randf() < 0.35:
		return pref[RunState.rng.randi() % pref.size()]
	return families[RunState.rng.randi() % families.size()]


static func _roll_item() -> Dictionary:
	var rarity := config().roll_rarity(RunState.wave, _luck(), RunState.rng)
	var pool: Array[ItemData] = []
	while pool.is_empty() and rarity >= 0:
		for it in ItemDB.all():
			if int(it.rarity) == rarity and Achievements.is_item_unlocked(String(it.id)) and (it.max_count <= 0 or int(RunState.items.get(String(it.id), 0)) < it.max_count):
				pool.append(it)
		rarity -= 1
	if pool.is_empty():
		return {}
	var item: ItemData = pool[RunState.rng.randi() % pool.size()]
	return {"type": "item", "id": String(item.id), "price": scaled_price(item.price), "locked": false}


static func scaled_price(base: int) -> int:
	return maxi(1, int(round(base * config().price_multiplier(RunState.wave) * RunState.get_danger().shop_price_multiplier)))


static func reroll_cost() -> int:
	return config().reroll_cost(RunState.wave, RunState.reroll_count)


## Silah alınabilir mi? Yer varsa ya da aynı aile+tier varsa (birleşir)
static func can_take_weapon(family: String, tier: int) -> bool:
	if RunState.has_weapon_slot():
		return true
	return tier < GameConst.MAX_TIER and _same_weapon_index(family, tier) != -1


static func _same_weapon_index(family: String, tier: int) -> int:
	for i in RunState.weapons.size():
		if RunState.weapons[i]["family"] == family and int(RunState.weapons[i]["tier"]) == tier:
			return i
	return -1


## Teklifi satın alır. Başarılıysa true.
static func buy(offer: Dictionary) -> bool:
	var price := int(offer["price"])
	if RunState.materials < price:
		return false
	if offer["type"] == "weapon":
		var family: String = offer["family"]
		var tier := int(offer["tier"])
		if not can_take_weapon(family, tier):
			return false
		RunState.spend_materials(price)
		if RunState.has_weapon_slot():
			RunState.add_weapon(family, tier)
		else:
			# Yer yok: aynı silahla birleşip bir üst tier olur
			var idx := _same_weapon_index(family, tier)
			RunState.weapons[idx]["tier"] = tier + 1
			Events.weapons_changed.emit()
		return true
	RunState.spend_materials(price)
	RunState.add_item(str(offer["id"]))
	return true


static func sell_price(index: int) -> int:
	var w: Dictionary = RunState.weapons[index]
	var data := Evolution.data_for(w)
	return maxi(1, int(round(scaled_price(data.price) * config().sell_ratio))) if data else 1


static func sell(index: int) -> bool:
	if RunState.weapons.size() <= 1 or index < 0 or index >= RunState.weapons.size():
		return false
	var gain := sell_price(index)
	RunState.remove_weapon(index)
	RunState.materials += gain
	Events.materials_changed.emit(RunState.materials)
	return true


## --auto test: önce silah (yer/birleşme varsa), sonra eşya; parası yettiğince
static func auto_shop(offers: Array) -> Array:
	var bought: PackedStringArray = []
	var guard := 0
	var changed := true
	while changed and guard < 20:
		guard += 1
		changed = false
		for o in offers.duplicate():
			if buy(o):
				offers.erase(o)
				bought.append(o.get("family", o.get("id", "?")) + ("_%d" % int(o["tier"]) if o["type"] == "weapon" else ""))
				changed = true
		if offers.is_empty() and RunState.materials >= reroll_cost() * 3:
			RunState.spend_materials(reroll_cost())
			RunState.reroll_count += 1
			offers = refill([])
			changed = true
	print("[Vlys] Mağaza (otomatik): alınan: %s | silahlar: %s | eşya: %d | kalan malzeme: %d" % [
		", ".join(bought), str(RunState.weapons), RunState.items.size(), RunState.materials])
	return offers


# ---------------- Boss Sandığı ----------------

## Boss Sandığı teklifleri: 3 kart, garantili yüksek nadirlik (eşya: epik/efsanevi, silah: Tier III/IV).
## En az bir silah ve bir eşya. Tier IV silah 12. dalgadan sonra (erken dalgada güç patlaması olmasın).
static func boss_chest_offers(wave: int) -> Array:
	var out: Array = []
	var legendary_chance := clampf(0.2 + 0.02 * wave, 0.2, 0.6)
	var kinds := ["weapon", "item", "weapon" if RunState.rng.randf() < 0.4 else "item"]
	for kind in kinds:
		var legendary := RunState.rng.randf() < legendary_chance
		var o := _chest_weapon(legendary and wave >= 12, out) if kind == "weapon" else _chest_item(legendary, out)
		if o.is_empty():
			o = _chest_item(legendary, out) if kind == "weapon" else _chest_weapon(false, out)
		if not o.is_empty():
			out.append(o)
	return out


static func _chest_weapon(tier4: bool, taken: Array) -> Dictionary:
	var families := WeaponDB.families_for(RunState.get_character())
	if families.is_empty():
		return {}
	var owned := []
	for w in RunState.weapons:
		if w["family"] in families:
			owned.append(w["family"])
	for attempt in 8:
		var family: String = owned.pick_random() if (not owned.is_empty() and RunState.rng.randf() < 0.4) else _pick_family(families)
		var tier := 4 if tier4 else (3 if RunState.wave >= 8 else 2)   # ilk boss (4) Tier II: erken güç sıçraması olmasın
		if WeaponDB.get_weapon(family, tier) == null:
			continue
		var dup := false
		for t in taken:
			if t.get("family", "") == family:
				dup = true
		if dup:
			continue
		return {"type": "weapon", "family": family, "tier": tier, "price": 0, "locked": false}
	return {}


static func _chest_item(legendary: bool, taken: Array) -> Dictionary:
	var want := int(GameConst.Rarity.LEGENDARY) if legendary else int(GameConst.Rarity.EPIC)
	var pool: Array[ItemData] = []
	for r in [want, int(GameConst.Rarity.EPIC), int(GameConst.Rarity.LEGENDARY)]:
		for it in ItemDB.all():
			if int(it.rarity) != r or "cursed" in it.tags or not Achievements.is_item_unlocked(String(it.id)):
				continue
			if it.max_count > 0 and int(RunState.items.get(String(it.id), 0)) >= it.max_count:
				continue
			var dup := false
			for t in taken:
				if t.get("id", "") == String(it.id):
					dup = true
			if not dup:
				pool.append(it)
		if not pool.is_empty():
			break
	if pool.is_empty():
		return {}
	var item: ItemData = pool[RunState.rng.randi() % pool.size()]
	return {"type": "item", "id": String(item.id), "price": 0, "locked": false}


## Ücretsiz sandık ödülünü alır (silah yeri yoksa aynısıyla birleşir). Başarılıysa true.
static func take_free(offer: Dictionary) -> bool:
	if offer.is_empty():
		return false
	var o := offer.duplicate()
	o["price"] = 0
	return buy(o)


## Sandık teklifi alınabilir mi?
static func can_take(offer: Dictionary) -> bool:
	if offer.get("type", "") == "weapon":
		return can_take_weapon(offer["family"], int(offer["tier"]))
	return true
