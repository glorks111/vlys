class_name Weapon
extends Node2D
## Oyuncunun etrafındaki halkada duran tek bir silah.
## Kendi hedefini seçer (menzildeki en yakın düşman), ona döner ve bekleme süresi dolunca saldırır.
## Yakın dövüş: tween ile hamle + geometrik vuruş sorgusu. Ateşli: havuzdan mermi.
## Görünüm şimdilik koddan çizilir; data.icon/sprite eklenince _draw yerine Sprite2D kullanılabilir.

const PROJECTILE_SCENE := preload("res://src/weapons/projectile.tscn")
const RETARGET_INTERVAL := 0.12
const OUTLINE := Color("2b1d2e")

var data: WeaponData
var player: Player
var slot_position: Vector2 = Vector2.ZERO   ## halkadaki yeri (oyuncuya göre)

var _cooldown: float = 0.0
var _retarget_timer: float = 0.0
var _target: Enemy
var _aim_angle: float = 0.0
var _attacking: bool = false
var _flash_timer: float = 0.0   ## namlu ateşi
var _tween: Tween
var _t4_count: int = 0   ## Tier IV gücü sayacı
var _kick: float = 0.0   ## geri tepme açısı (namlu yukarı kalkar, hızla söner)
var _flash_rot: float = 0.0


func setup(p_data: WeaponData, p_player: Player) -> void:
	data = p_data
	player = p_player
	_cooldown = randf_range(0.0, 0.3)   # hepsi aynı anda ateşlemesin
	z_index = 5
	queue_redraw()


func _physics_process(delta: float) -> void:
	if data == null or player == null:
		return
	_cooldown -= delta
	_retarget_timer -= delta
	if _retarget_timer <= 0.0 or not _is_target_valid():
		_target = Combat.nearest_enemy(player.global_position + slot_position, effective_range())
		_retarget_timer = RETARGET_INTERVAL

	if not _attacking:
		position = position.lerp(slot_position, 1.0 - exp(-18.0 * delta))
		if _target:
			var desired := (_target.global_position - global_position).angle()
			_aim_angle = lerp_angle(_aim_angle, desired, 1.0 - exp(-22.0 * delta))
		_apply_rotation(_aim_angle)
		if _target and _cooldown <= 0.0 and player.controls_enabled:
			_attack()

	if _kick != 0.0:
		_kick = move_toward(_kick, 0.0, delta * 3.2)
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			queue_redraw()


# ---------------- Statlar ----------------

func effective_range() -> float:
	var bonus := player.stats.attack_range
	if data.is_melee():
		bonus *= 0.5   # yakın dövüş menzil statından yarı yararlanır
	return maxf((data.attack_range + bonus) * player.range_multiplier, 40.0)


func effective_cooldown() -> float:
	var atk := player.stats.attack_speed_pct
	if not data.is_melee() and player.character:
		atk += player.character.ranged_attack_speed_bonus
	var mult := player.fire_rate_mult
	if player.hp < player.max_hp * 0.3 and RunState.item_tag_count("adrenaline") > 0:
		mult *= 2.0   # Adrenalin İğnesi
	return maxf(data.cooldown / maxf(1.0 + atk / 100.0, 0.2) / mult, 0.04)


## Kritik öncesi hasar
func base_damage() -> float:
	var stat := player.stats.melee_damage if data.is_melee() else player.stats.ranged_damage
	var mult := player.melee_multiplier if data.is_melee() else player.ranged_multiplier
	var pct := player.stats.damage_pct + player.kill_stack_pct
	if WeaponDB.is_signature_of(String(data.family), player.character):
		pct += WeaponDB.SIGNATURE_BONUS   # mesleğin imza silahı
	var dmg := (data.base_damage + stat * data.stat_scaling) * (1.0 + pct / 100.0) * mult * player.damage_mult_bonus
	return maxf(dmg, 1.0)


func crit_chance() -> float:
	var c := data.crit_chance + player.stats.get_capped(&"crit_chance") / 100.0
	if player.character:
		if not data.is_melee():
			c += player.character.ranged_crit_bonus / 100.0
		c *= player.character.crit_chance_multiplier
	return c


func life_steal_chance() -> float:
	return player.stats.get_capped(&"life_steal") / 100.0


func _aoe_mult() -> float:
	return player.character.explosion_radius_multiplier if player and player.character else 1.0


func _make_hit(direction: Vector2, knockback: float) -> HitInfo:
	var info := Combat.roll(base_damage(), crit_chance(), data.crit_multiplier)
	info.direction = direction
	info.knockback = knockback
	info.life_steal_chance = life_steal_chance()
	info.effects = _hit_effects()
	info.source = &"melee" if data.is_melee() else &"ranged"
	return info


## Silahın efektleri + (yakın dövüşse) karakterin yakın dövüş efektleri
func _hit_effects() -> Array:
	var out: Array = data.effects
	if player.character:
		if data.is_melee() and not player.character.melee_hit_effects.is_empty():
			out = out + player.character.melee_hit_effects
		if not player.character.all_hit_effects.is_empty():
			out = out + player.character.all_hit_effects
	return out


# ---------------- Saldırı ----------------

func _is_target_valid() -> bool:
	return _target != null and is_instance_valid(_target) and _target.is_alive


func _attack() -> void:
	_cooldown = effective_cooldown()
	if data.is_melee():
		_melee_attack()
	else:
		_ranged_attack()
	if data.tier >= 4:
		_t4_count += 1
		if _t4_count % tier4_every(data) == 0:
			_tier4_power()


func _ranged_attack() -> void:
	var dir := Vector2.from_angle(_aim_angle)
	var muzzle := global_position + dir * _muzzle_length()
	var count := maxi(1, data.projectile_count)
	var dmg := base_damage()
	for i in count:
		var angle := _aim_angle
		if count > 1:
			angle += deg_to_rad(lerpf(-data.spread_degrees * 0.5, data.spread_degrees * 0.5, float(i) / (count - 1)))
		if data.inaccuracy_degrees > 0.0:
			angle += deg_to_rad(randf_range(-data.inaccuracy_degrees, data.inaccuracy_degrees))
		var p := Pools.spawn(PROJECTILE_SCENE, Game.current.projectiles_root) as Projectile
		p.launch(muzzle, Vector2.from_angle(angle), data, dmg, crit_chance(), life_steal_chance(), effective_range())
		p._aoe_radius *= _aoe_mult()   # Madenci: daha geniş patlama
		Synergy.empower_shot(p)
	Sfx.weapon_fire(data.family, false)
	_flash_timer = 0.07
	_flash_rot = randf_range(-0.35, 0.35)
	queue_redraw()
	# Geri tepme: geri itilme + namlunun yukarı kalkması
	var heavy := data.style == WeaponData.Style.PIERCE or data.style == WeaponData.Style.EXPLOSIVE
	position -= dir * (11.0 if heavy else 6.0)
	_kick = 0.32 if heavy else 0.16


func _melee_attack() -> void:
	_attacking = true
	Sfx.weapon_fire(data.family, true)
	var to_target := _target.global_position - global_position
	var dir := to_target.normalized()
	var reach := clampf(to_target.length(), 30.0, effective_range())
	var speed_scale := clampf(effective_cooldown() / 0.6, 0.35, 1.0)
	var start := slot_position
	_aim_angle = dir.angle()
	_apply_rotation(_aim_angle)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()

	match data.style:
		WeaponData.Style.STAB:
			var tip := start + dir * maxf(reach - 18.0, 10.0)
			_tween.tween_property(self, "position", tip, 0.07 * speed_scale)
			_tween.tween_callback(func() -> void: _hit_circle(global_position + dir * 22.0, 26.0, dir))
			_tween.tween_property(self, "position", start, 0.12 * speed_scale)
		WeaponData.Style.THRUST:
			var thrust_len := effective_range() * 0.75
			_tween.tween_property(self, "position", start - dir * 12.0, 0.08 * speed_scale)
			_tween.tween_property(self, "position", start + dir * thrust_len, 0.08 * speed_scale)
			_tween.tween_callback(func() -> void:
				var tip := global_position + dir * _muzzle_length()
				_hit_segment(player.global_position + start, tip, 22.0, dir))
			_tween.tween_property(self, "position", start, 0.16 * speed_scale)
		WeaponData.Style.SWING:
			var half := deg_to_rad(data.swing_arc_degrees) * 0.5
			var mid := start + dir * minf(reach * 0.4, 50.0)
			_tween.tween_property(self, "position", mid, 0.06 * speed_scale)
			_tween.parallel().tween_method(_apply_rotation, _aim_angle - half, _aim_angle - half, 0.06 * speed_scale)
			_tween.tween_method(_apply_rotation, _aim_angle - half, _aim_angle + half, 0.12 * speed_scale)
			_tween.parallel().tween_callback(func() -> void:
				_hit_sector(global_position, dir, effective_range(), half, dir)).set_delay(0.06 * speed_scale)
			_tween.tween_property(self, "position", start, 0.12 * speed_scale)
			_tween.parallel().tween_method(_apply_rotation, _aim_angle + half, _aim_angle, 0.12 * speed_scale)
		WeaponData.Style.SMASH:
			var impact := start + dir * maxf(reach - 25.0, 10.0)
			_tween.tween_property(self, "position", start - dir * 18.0 + Vector2(0, -18), 0.16 * speed_scale)
			_tween.tween_property(self, "position", impact, 0.07 * speed_scale).set_ease(Tween.EASE_IN)
			_tween.tween_callback(func() -> void:
				var center := global_position + dir * 36.0
				var smash_r := maxf(data.aoe_radius, 50.0) * _aoe_mult()
				_hit_circle(center, smash_r, dir)
				Fx.explosion(center, smash_r * 0.8)
				Events.screen_shake_requested.emit(0.2, 0.15))
			_tween.tween_interval(0.06 * speed_scale)
			_tween.tween_property(self, "position", start, 0.18 * speed_scale)
		_:
			_tween.tween_interval(0.1)

	_tween.tween_callback(func() -> void: _attacking = false)


func _hit_circle(center: Vector2, r: float, dir: Vector2) -> void:
	MapProp.hit_circle(center, r)
	for e in Combat.enemies_in_circle(center, r):
		Combat.apply_hit(e, _make_hit((e.global_position - player.global_position).normalized() if dir == Vector2.ZERO else dir, data.knockback))


func _hit_segment(a: Vector2, b: Vector2, half_width: float, dir: Vector2) -> void:
	MapProp.hit_segment(a, b, half_width)
	for e in Combat.enemies_in_segment(a, b, half_width):
		Combat.apply_hit(e, _make_hit(dir, data.knockback))


func _hit_sector(origin: Vector2, dir: Vector2, r: float, half_angle: float, _push_dir: Vector2) -> void:
	MapProp.hit_sector(origin, dir, r, half_angle)
	for e in Combat.enemies_in_sector(origin, dir, r, half_angle):
		Combat.apply_hit(e, _make_hit((e.global_position - origin).normalized(), data.knockback))


# ---------------- Tier IV gücü ----------------

## Güç türü: yakın dövüş = şok dalgası, ateşli = mermi halkası, patlayıcı = misket, alev = cehennem halkası
static func tier4_kind(d: WeaponData) -> String:
	if d.is_melee():
		return "shockwave"
	match d.style:
		WeaponData.Style.EXPLOSIVE:
			return "cluster"
		WeaponData.Style.FLAME:
			return "inferno"
	return "nova"


static func tier4_every(d: WeaponData) -> int:
	match tier4_kind(d):
		"shockwave":
			return 4
		"cluster":
			return 3
		"inferno":
			return 5
	return 12 if d.style == WeaponData.Style.AUTO else 6


func _tier4_power() -> void:
	var kind := tier4_kind(data)
	var center := player.global_position
	match kind:
		"shockwave":
			var r := 170.0
			for e in Combat.enemies_in_circle(center, r):
				Combat.apply_hit(e, _make_hit((e.global_position - center).normalized(), data.knockback + 12.0))
			MapProp.hit_circle(center, r)
			RingFx.spawn(center, r, data.get_tier_color())
			Events.screen_shake_requested.emit(0.2, 0.12)
		"nova":
			var dmg := base_damage() * 0.7
			for i in 8:
				var p := Pools.spawn(PROJECTILE_SCENE, Game.current.projectiles_root) as Projectile
				p.launch(global_position, Vector2.from_angle(TAU * i / 8.0 + _aim_angle), data, dmg, crit_chance(), life_steal_chance(), effective_range() * 0.8)
			RingFx.spawn(global_position, 60.0, data.get_tier_color())
		"cluster":
			var at := _target.global_position if _is_target_valid() else global_position + Vector2.from_angle(_aim_angle) * 200.0
			var dmg := base_damage() * 0.6
			var r := maxf(data.aoe_radius * 0.7, 60.0) * _aoe_mult()
			for i in 3:
				var off := Vector2.from_angle(TAU * i / 3.0 + randf()) * r * 1.1
				get_tree().create_timer(0.12 + i * 0.1, false).timeout.connect(
					Combat.explode.bind(at + off, r, dmg, crit_chance(), data.crit_multiplier, data.knockback, 0.0, data.effects, &"ranged"))
		"inferno":
			var r := 160.0
			for e in Combat.enemies_in_circle(center, r):
				var info := _make_hit((e.global_position - center).normalized(), 6.0)
				info.amount = maxi(1, roundi(info.amount * 0.5))
				Combat.apply_hit(e, info)
				for fx: HitEffect in data.effects:
					fx.try_apply(e)
			RingFx.spawn(center, r, Color("ff7a2a"))
	DangerLog.once("t4_" + kind, "[Vlys] Tier IV gücü: %s" % kind)


func _apply_rotation(angle: float) -> void:
	scale.y = -1.0 if cos(angle) < 0.0 else 1.0   # sola nişan alınca ters dönmesin
	rotation = angle - _kick * scale.y   # geri tepmede namlu ekranın üstüne doğru kalkar


# ---------------- Görünüm (yer tutucu çizim, +x yönüne bakar) ----------------

func _muzzle_length() -> float:
	match String(data.family):
		"knife": return 28.0
		"sword": return 48.0
		"hammer": return 44.0
		"spear": return 66.0
		"axe": return 40.0
		"scythe": return 52.0
		"whip": return 60.0
		"pistol": return 22.0
		"shotgun": return 38.0
		"smg": return 30.0
		"sniper": return 56.0
		"rocket": return 36.0
		"bow": return 16.0
		"crossbow": return 30.0
		"flamethrower": return 40.0
		"spiked_bat": return 46.0
		"bat": return 44.0
		"machete": return 42.0
		"wrench": return 34.0
		"chainsaw": return 46.0
		"katana": return 54.0
		"revolver": return 28.0
		"dart": return 26.0
		"nailgun": return 26.0
		"molotov": return 14.0
		"cleaver": return 40.0
		"drill": return 40.0
		"pitchfork": return 70.0
		"skateboard": return 44.0
		"ritual_dagger": return 32.0
		"pickaxe": return 42.0
		"brass_knuckles": return 14.0
		"assault_rifle": return 44.0
		"grenade_launcher": return 34.0
		"slingshot": return 14.0
		"syringe_gun": return 30.0
		"taser": return 22.0
		"acid_sprayer": return 38.0
		"dynamite": return 14.0
		"hunting_rifle": return 58.0
	return 24.0


func _draw() -> void:
	if data == null:
		return
	var tier := data.get_tier_color()
	var metal := Color("d7dde6")
	var dark := Color("5b6170")
	var wood := Color("9a6532")
	match String(data.family):
		"knife":
			_rect(Rect2(-8, -3, 12, 6), wood)
			_poly([Vector2(4, -4.5), Vector2(28, 0), Vector2(4, 4.5)], metal)
			_rect(Rect2(2, -5, 3, 10), tier)
		"sword":
			_rect(Rect2(-10, -3, 12, 6), wood)
			_rect(Rect2(1, -9, 5, 18), tier)
			_poly([Vector2(6, -4), Vector2(40, -3.5), Vector2(48, 0), Vector2(40, 3.5), Vector2(6, 4)], metal)
		"hammer":
			_rect(Rect2(-8, -3, 40, 6), wood)
			_rect(Rect2(28, -15, 18, 30), dark)
			_rect(Rect2(28, -4, 18, 8), tier)
		"spear":
			_rect(Rect2(-18, -2.5, 70, 5), wood)
			_rect(Rect2(46, -4, 5, 8), tier)
			_poly([Vector2(50, -7), Vector2(68, 0), Vector2(50, 7)], metal)
		"axe":
			_rect(Rect2(-10, -3, 46, 6), wood)
			_poly([Vector2(26, -4), Vector2(34, -18), Vector2(44, -14), Vector2(42, 0), Vector2(44, 14), Vector2(34, 18), Vector2(26, 4)], metal)
			_rect(Rect2(24, -5, 5, 10), tier)
		"scythe":
			_rect(Rect2(-14, -2.5, 60, 5), wood)
			_poly([Vector2(44, -4), Vector2(54, -6), Vector2(50, 12), Vector2(36, 28), Vector2(42, 10)], metal)
			_rect(Rect2(40, -5, 5, 10), tier)
		"whip":
			_rect(Rect2(-8, -3, 14, 6), wood)
			var pts := PackedVector2Array()
			for i in 9:
				var x := 6.0 + i * 6.5
				pts.append(Vector2(x, sin(i * 0.9 + _flash_phase()) * 4.0))
			draw_polyline(pts, OUTLINE, 6.0, true)
			draw_polyline(pts, Color("b07a45"), 3.0, true)
			draw_circle(pts[pts.size() - 1], 3.5, tier)
		"pistol":
			_rect(Rect2(-6, -1, 9, 13), wood)
			_rect(Rect2(-6, -7, 28, 9), dark)
			_rect(Rect2(-4, -6, 6, 4), tier)
		"shotgun":
			_rect(Rect2(-24, -4, 16, 10), wood)
			_rect(Rect2(-10, -6, 48, 7), dark)
			_rect(Rect2(4, 1, 18, 5), wood)
			_rect(Rect2(-8, -5, 6, 5), tier)
		"smg":
			_rect(Rect2(-6, -7, 28, 11), dark)
			_rect(Rect2(6, 3, 6, 12), dark)
			_rect(Rect2(22, -4, 9, 4), metal)
			_rect(Rect2(-4, -6, 6, 5), tier)
		"sniper":
			_rect(Rect2(-26, -4, 16, 9), wood)
			_rect(Rect2(-12, -4, 70, 6), dark)
			_rect(Rect2(2, -12, 20, 6), Color("2f3440"))
			_rect(Rect2(-10, -3, 6, 4), tier)
		"rocket":
			_rect(Rect2(-20, -9, 56, 16), Color("6f8a3c"))
			_rect(Rect2(30, -11, 7, 20), dark)
			_rect(Rect2(-2, 6, 7, 10), dark)
			_rect(Rect2(-14, -8, 6, 14), tier)
		"bow":
			var arc := PackedVector2Array()
			for i in 11:
				var a := lerpf(-1.25, 1.25, i / 10.0)
				arc.append(Vector2(cos(a) * 16.0 - 6.0, sin(a) * 26.0))
			draw_polyline(arc, OUTLINE, 7.0, true)
			draw_polyline(arc, wood, 3.5, true)
			draw_line(arc[0], arc[10], Color("f2ead8"), 1.5, true)
			_rect(Rect2(6, -4, 6, 8), tier)
		"crossbow":
			_rect(Rect2(-14, -3, 44, 7), wood)
			_poly([Vector2(18, -20), Vector2(24, -20), Vector2(24, 20), Vector2(18, 20)], dark)
			draw_line(Vector2(19, -19), Vector2(4, 0), Color("f2ead8"), 1.5, true)
			draw_line(Vector2(19, 19), Vector2(4, 0), Color("f2ead8"), 1.5, true)
			_rect(Rect2(-12, -2, 6, 5), tier)
		"flamethrower":
			_rect(Rect2(-22, -10, 14, 20), Color("d0473d"))
			_rect(Rect2(-8, -5, 44, 8), dark)
			_rect(Rect2(4, 3, 6, 10), dark)
			_rect(Rect2(-20, -4, 10, 6), tier)
		"bat":   # tahta beyzbol sopası
			_poly([Vector2(-8, -3), Vector2(10, -4), Vector2(44, -7), Vector2(46, 0), Vector2(44, 7), Vector2(10, 4), Vector2(-8, 3)], Color("c48a4a"))
			_rect(Rect2(-10, -4, 8, 8), Color("2b2b2b"))
			_rect(Rect2(4, -4, 4, 8), tier)
		"spiked_bat":   # çivili beyzbol sopası
			for x in [20.0, 27.0, 34.0, 41.0]:
				draw_line(Vector2(x, -12), Vector2(x + 2, 12), OUTLINE, 3.0)
				draw_line(Vector2(x, -11), Vector2(x + 2, 11), Color("b8bec8"), 1.6)
			_poly([Vector2(-8, -3), Vector2(10, -4), Vector2(46, -8), Vector2(48, 0), Vector2(46, 8), Vector2(10, 4), Vector2(-8, 3)], Color("9a6532"))
			draw_circle(Vector2(30, 2), 2.2, Color("8c2a2a"))
			draw_circle(Vector2(39, -2), 1.8, Color("8c2a2a"))
			_rect(Rect2(-10, -4, 8, 8), Color("2b2b2b"))
			_rect(Rect2(4, -4, 4, 8), tier)
		"machete":
			_rect(Rect2(-10, -3, 14, 6), Color("3a2a22"))
			_poly([Vector2(4, -5), Vector2(36, -6), Vector2(43, -2), Vector2(40, 5), Vector2(4, 4)], metal)
			draw_line(Vector2(6, 3), Vector2(38, 3), Color("8c2a2a"), 2.0)   # pas/kan izi
			_rect(Rect2(2, -6, 3, 12), tier)
		"wrench":
			_rect(Rect2(-8, -3, 32, 6), Color("9aa3b0"))
			_poly([Vector2(22, -10), Vector2(34, -10), Vector2(34, -3), Vector2(28, -3), Vector2(28, 3), Vector2(34, 3), Vector2(34, 10), Vector2(22, 10)], Color("9aa3b0"))
			_rect(Rect2(-6, -2, 6, 4), tier)
		"chainsaw":
			_rect(Rect2(-14, -9, 22, 16), Color("e0892b"))
			_rect(Rect2(-10, -13, 12, 5), dark)
			_poly([Vector2(8, -6), Vector2(44, -5), Vector2(47, 0), Vector2(44, 5), Vector2(8, 6)], metal)
			var teeth := PackedVector2Array()
			for i in 10:
				teeth.append(Vector2(10 + i * 3.6, -7.5 if i % 2 == 0 else -5.0))
			draw_polyline(teeth, OUTLINE, 1.5)
			_rect(Rect2(-12, -6, 5, 10), tier)
		"katana":
			_rect(Rect2(-14, -2.5, 14, 5), Color("2b2b3a"))
			_rect(Rect2(-1, -6, 3, 12), tier)
			var blade := PackedVector2Array()
			for i in 9:
				var x := 2.0 + i * 6.5
				blade.append(Vector2(x, -3.0 - pow(i / 8.0, 2.0) * 3.0))
			for i in range(8, -1, -1):
				var x := 2.0 + i * 6.5
				blade.append(Vector2(x, 2.0 - pow(i / 8.0, 2.0) * 4.0))
			_poly(blade, Color("e8edf2"))
		"revolver":
			_rect(Rect2(-6, -1, 9, 13), wood)
			_rect(Rect2(-2, -8, 12, 10), dark)
			_rect(Rect2(8, -7, 20, 5), Color("8a8f99"))
			_rect(Rect2(-4, -7, 5, 4), tier)
		"dart":
			_rect(Rect2(-6, -1, 9, 12), Color("e8e8e8"))
			_rect(Rect2(-6, -7, 30, 8), Color("4fa36b"))
			_rect(Rect2(20, -5, 6, 4), dark)
			_rect(Rect2(-4, -6, 5, 4), tier)
		"nailgun":
			_rect(Rect2(-8, -9, 30, 13), Color("e0c02b"))
			_rect(Rect2(-2, 3, 8, 12), dark)
			_rect(Rect2(20, -5, 8, 6), dark)
			_rect(Rect2(-6, -8, 5, 5), tier)
		"molotov":
			_poly([Vector2(-8, -7), Vector2(4, -7), Vector2(8, -3), Vector2(8, 3), Vector2(4, 7), Vector2(-8, 7)], Color(0.45, 0.7, 0.35, 0.9))
			_rect(Rect2(8, -2.5, 6, 5), Color("6f8a3c"))
			_rect(Rect2(13, -2, 6, 4), Color("e8dcc0"))   # bez fitil
			draw_circle(Vector2(20, 0), 3.5, Color(1.0, 0.6, 0.15, 0.9))
			draw_rect(Rect2(-6, -2, 4, 4), tier)
		"cleaver":   # kasap satırı: geniş dikdörtgen bıçak, delikli
			_rect(Rect2(-10, -3, 16, 6), Color("3a2a22"))
			_poly([Vector2(6, -14), Vector2(40, -14), Vector2(42, 6), Vector2(6, 6)], metal)
			draw_circle(Vector2(34, -8), 2.6, OUTLINE)
			draw_line(Vector2(8, 4), Vector2(40, 4), Color("8c2a2a"), 2.0)
			_rect(Rect2(3, -5, 4, 10), tier)
		"drill":   # akülü matkap
			_rect(Rect2(-8, -1, 9, 14), dark)
			_rect(Rect2(-10, -9, 26, 11), Color("e0a32b"))
			_rect(Rect2(16, -6, 6, 6), dark)
			var bit := PackedVector2Array([Vector2(22, -3), Vector2(40, -1), Vector2(40, 1), Vector2(22, 1)])
			_poly(bit, metal)
			for x in [26.0, 31.0, 36.0]:
				draw_line(Vector2(x, -3), Vector2(x + 2, 1), OUTLINE, 1.2)
			_rect(Rect2(-8, 8, 9, 5), tier)
		"pitchfork":   # yaba
			_rect(Rect2(-18, -2.5, 66, 5), wood)
			_rect(Rect2(46, -10, 5, 20), metal)
			for y in [-8.0, 0.0, 8.0]:
				_poly([Vector2(50, y - 1.5), Vector2(68, y - 1.0), Vector2(71, y), Vector2(68, y + 1.0), Vector2(50, y + 1.5)], metal)
			_rect(Rect2(40, -4, 5, 8), tier)
		"skateboard":   # kaykay (yandan, tekerlekli)
			_poly([Vector2(-6, -4), Vector2(40, -4), Vector2(46, -8), Vector2(46, -2), Vector2(40, 3), Vector2(-6, 3), Vector2(-10, -1)], Color("c0462f"))
			draw_line(Vector2(0, -1), Vector2(36, -1), Color("ffd84a"), 2.0)
			for x in [4.0, 32.0]:
				_circle_out(Vector2(x, 6), 3.6, Color("f2ead8"))
			_rect(Rect2(14, -4, 6, 7), tier)
		"ritual_dagger":   # kıvrık ayin hançeri
			_rect(Rect2(-8, -3, 12, 6), Color("3b1f3a"))
			_poly([Vector2(4, -5), Vector2(14, -6), Vector2(24, -3), Vector2(32, -7), Vector2(28, 0), Vector2(18, 4), Vector2(4, 5)], Color("c9c2d6"))
			draw_circle(Vector2(-8, 0), 3.4, Color("b8202a"))
			_rect(Rect2(2, -7, 3, 14), tier)
		"pickaxe":   # kazma
			_rect(Rect2(-10, -3, 46, 6), wood)
			_poly([Vector2(32, -4), Vector2(26, -12), Vector2(14, -20), Vector2(30, -16), Vector2(38, -6), Vector2(38, 6), Vector2(30, 16), Vector2(14, 20), Vector2(26, 12), Vector2(32, 4)], Color("8a8f99"))
			_rect(Rect2(28, -5, 6, 10), tier)
		"brass_knuckles":   # muşta
			_rect(Rect2(-4, -10, 10, 20), Color("c9a34a"))
			for y in [-8.0, -3.0, 2.0, 7.0]:
				_circle_out(Vector2(9, y + 0.5), 3.0, Color("e0bd5a"))
			_rect(Rect2(-6, -4, 4, 8), tier)
		"assault_rifle":   # taarruz tüfeği
			_rect(Rect2(-24, -4, 16, 9), Color("3a3d42"))
			_rect(Rect2(-10, -7, 40, 10), dark)
			_rect(Rect2(28, -4, 16, 4), metal)
			_poly([Vector2(4, 3), Vector2(12, 3), Vector2(14, 16), Vector2(7, 16)], Color("3a3d42"))
			_rect(Rect2(-4, 2, 6, 9), dark)
			_rect(Rect2(-6, -11, 22, 4), Color("2f3440"))
			_rect(Rect2(-8, -6, 6, 5), tier)
		"grenade_launcher":   # tek atımlık bomba atar
			_rect(Rect2(-20, -4, 14, 10), wood)
			_rect(Rect2(-8, -9, 42, 15), Color("6f8a3c"))
			_rect(Rect2(-2, 5, 7, 10), dark)
			draw_circle(Vector2(34, -1.5), 5.5, OUTLINE)
			_rect(Rect2(-6, -8, 6, 6), tier)
		"slingshot":   # Y sapan
			_rect(Rect2(-8, -3, 12, 6), wood)
			_poly([Vector2(2, -3), Vector2(12, -14), Vector2(16, -12), Vector2(6, 0), Vector2(16, 12), Vector2(12, 14), Vector2(2, 3)], wood)
			draw_line(Vector2(14, -13), Vector2(6, 0), Color("d0473d"), 1.8)
			draw_line(Vector2(14, 13), Vector2(6, 0), Color("d0473d"), 1.8)
			draw_circle(Vector2(6, 0), 3.0, Color("8a8f99"))
			_rect(Rect2(-6, -2, 4, 4), tier)
		"syringe_gun":   # şırınga tabancası
			_rect(Rect2(-6, -1, 9, 12), Color("e8e8e8"))
			_rect(Rect2(-8, -7, 24, 9), Color("e8e8e8"))
			_rect(Rect2(0, -6, 14, 5), Color(0.35, 0.85, 0.45, 0.9))
			draw_line(Vector2(16, -2.5), Vector2(30, -2.5), OUTLINE, 3.0)
			draw_line(Vector2(16, -2.5), Vector2(29, -2.5), metal, 1.4)
			_rect(Rect2(-6, -6, 4, 4), tier)
		"taser":   # şok tabancası
			_rect(Rect2(-6, -1, 9, 12), Color("2b2b2b"))
			_rect(Rect2(-6, -8, 26, 10), Color("e0c02b"))
			_rect(Rect2(18, -7, 4, 8), dark)
			if _flash_timer > 0.0:
				draw_polyline(PackedVector2Array([Vector2(22, -3), Vector2(27, -7), Vector2(30, 0), Vector2(35, -4)]), Color("aee8ff"), 2.0)
			_rect(Rect2(-4, -7, 5, 4), tier)
		"acid_sprayer":   # sırtta tank, asit püskürtücü
			_rect(Rect2(-22, -10, 14, 20), Color("6fbf3a"))
			draw_circle(Vector2(-15, -2), 2.6, Color("e8ffb0"))
			_rect(Rect2(-8, -5, 38, 8), dark)
			_rect(Rect2(28, -7, 8, 12), Color("3a3d42"))
			_rect(Rect2(4, 3, 6, 10), dark)
			_rect(Rect2(-20, -4, 10, 6), tier)
		"dynamite":   # dinamit lokumu demeti
			for y in [-6.0, 0.0, 6.0]:
				_rect(Rect2(-8, y - 3, 18, 6), Color("c8352b"))
			_rect(Rect2(-2, -9, 4, 18), Color("3a2a22"))
			draw_line(Vector2(10, 0), Vector2(18, -4), Color("e8dcc0"), 2.0)
			draw_circle(Vector2(19, -5), 3.0, Color(1.0, 0.7, 0.2, 0.95))
			_rect(Rect2(-8, -2, 3, 4), tier)
		"hunting_rifle":   # dürbünlü av tüfeği, ahşap dipçik
			_rect(Rect2(-26, -4, 20, 10), wood)
			_rect(Rect2(-8, -4, 64, 6), Color("4a4f5a"))
			_rect(Rect2(-6, -3, 20, 7), wood)
			_rect(Rect2(4, -12, 22, 6), Color("2f3440"))
			draw_circle(Vector2(26, -9), 2.4, Color("7ad0ff"))
			_rect(Rect2(-12, -3, 6, 4), tier)
	if _flash_timer > 0.0 and not data.is_melee() and data.style != WeaponData.Style.FLAME and not data.family in [&"molotov", &"dynamite", &"slingshot", &"taser", &"acid_sprayer", &"syringe_gun"]:
		_draw_muzzle_flash(_muzzle_length())


func _flash_phase() -> float:
	return 2.0 if _attacking else 0.0


## Namlu parlaması: yumuşak hale + yıldız alev + beyaz çekirdek + kıvılcımlar
func _draw_muzzle_flash(m: float) -> void:
	var k := clampf(_flash_timer / 0.07, 0.0, 1.0)
	var c := Vector2(m + 6.0, 0)
	draw_circle(c, 18.0 * k, Color(1.0, 0.75, 0.3, 0.18))
	draw_circle(c, 11.0 * k, Color(1.0, 0.85, 0.45, 0.3))
	var star := PackedVector2Array()
	for i in 10:
		var a := _flash_rot + TAU * i / 10.0
		var r := (20.0 if i == 0 else (12.0 if i % 2 == 0 else 5.0)) * (0.6 + 0.4 * k)
		star.append(c + Vector2(cos(a) * r * (1.5 if i == 0 else 1.0), sin(a) * r))
	draw_colored_polygon(star, Color("ffd45a"))
	draw_colored_polygon(DrawUtil.ellipse_points(c + Vector2(2, 0), 8.0 * k, 4.5 * k, 10), Color("fff8d8"))
	for i in 3:
		var a := _flash_rot * 2.0 + (i - 1) * 0.5
		var d := Vector2.from_angle(a)
		draw_line(c + d * 10.0, c + d * (16.0 + 6.0 * k), Color(1.0, 0.9, 0.5, 0.8 * k), 1.5)


func _circle_out(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r + 1.25, OUTLINE)
	draw_circle(c, r - 0.5, col)


func _rect(r: Rect2, col: Color) -> void:
	DrawUtil.fill(self, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)
	if r.size.y >= 5.0 and col.a > 0.5:   # üst kenar metal/ahşap parlaması
		draw_line(r.position + Vector2(1.5, 1.2), Vector2(r.end.x - 1.5, r.position.y + 1.2), Color(col.lightened(0.5), 0.6), 1.2)
	draw_rect(r, OUTLINE, false, 2.5)


func _poly(pts: Array, col: Color, outlined: bool = true) -> void:
	var packed := PackedVector2Array(pts)
	DrawUtil.fill(self, packed, col)
	if outlined and col.a > 0.5:
		DrawUtil._rim_light(self, packed, col)
	if outlined:
		packed.append(packed[0])
		draw_polyline(packed, OUTLINE, 2.5, true)
