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
	return maxf(data.cooldown / maxf(1.0 + player.stats.attack_speed_pct / 100.0, 0.2), 0.06)


## Kritik öncesi hasar
func base_damage() -> float:
	var stat := player.stats.melee_damage if data.is_melee() else player.stats.ranged_damage
	var mult := player.melee_multiplier if data.is_melee() else player.ranged_multiplier
	var dmg := (data.base_damage + stat * data.stat_scaling) * (1.0 + player.stats.damage_pct / 100.0) * mult
	return maxf(dmg, 1.0)


func crit_chance() -> float:
	return data.crit_chance + player.stats.get_capped(&"crit_chance") / 100.0


func life_steal_chance() -> float:
	return player.stats.get_capped(&"life_steal") / 100.0


func _make_hit(direction: Vector2, knockback: float) -> HitInfo:
	var info := Combat.roll(base_damage(), crit_chance(), data.crit_multiplier)
	info.direction = direction
	info.knockback = knockback
	info.life_steal_chance = life_steal_chance()
	return info


# ---------------- Saldırı ----------------

func _is_target_valid() -> bool:
	return _target != null and is_instance_valid(_target) and _target.is_alive


func _attack() -> void:
	_cooldown = effective_cooldown()
	if data.is_melee():
		_melee_attack()
	else:
		_ranged_attack()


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
	_flash_timer = 0.06
	queue_redraw()
	# Geri tepme
	position -= dir * (10.0 if data.style == WeaponData.Style.PIERCE or data.style == WeaponData.Style.EXPLOSIVE else 5.0)


func _melee_attack() -> void:
	_attacking = true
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
				_hit_circle(center, maxf(data.aoe_radius, 50.0), dir)
				Fx.explosion(center, maxf(data.aoe_radius, 50.0) * 0.8)
				Events.screen_shake_requested.emit(0.2, 0.15))
			_tween.tween_interval(0.06 * speed_scale)
			_tween.tween_property(self, "position", start, 0.18 * speed_scale)
		_:
			_tween.tween_interval(0.1)

	_tween.tween_callback(func() -> void: _attacking = false)


func _hit_circle(center: Vector2, r: float, dir: Vector2) -> void:
	for e in Combat.enemies_in_circle(center, r):
		Combat.apply_hit(e, _make_hit((e.global_position - player.global_position).normalized() if dir == Vector2.ZERO else dir, data.knockback))


func _hit_segment(a: Vector2, b: Vector2, half_width: float, dir: Vector2) -> void:
	for e in Combat.enemies_in_segment(a, b, half_width):
		Combat.apply_hit(e, _make_hit(dir, data.knockback))


func _hit_sector(origin: Vector2, dir: Vector2, r: float, half_angle: float, _push_dir: Vector2) -> void:
	for e in Combat.enemies_in_sector(origin, dir, r, half_angle):
		Combat.apply_hit(e, _make_hit((e.global_position - origin).normalized(), data.knockback))


func _apply_rotation(angle: float) -> void:
	rotation = angle
	scale.y = -1.0 if cos(angle) < 0.0 else 1.0   # sola nişan alınca ters dönmesin


# ---------------- Görünüm (yer tutucu çizim, +x yönüne bakar) ----------------

func _muzzle_length() -> float:
	match data.style:
		WeaponData.Style.STAB: return 28.0
		WeaponData.Style.SWING: return 48.0
		WeaponData.Style.SMASH: return 44.0
		WeaponData.Style.THRUST: return 66.0
		WeaponData.Style.SHOT: return 22.0
		WeaponData.Style.SPREAD: return 38.0
		WeaponData.Style.AUTO: return 30.0
		WeaponData.Style.PIERCE: return 56.0
		WeaponData.Style.EXPLOSIVE: return 36.0
	return 24.0


func _draw() -> void:
	if data == null:
		return
	var tier := data.get_tier_color()
	var metal := Color("d7dde6")
	var dark := Color("5b6170")
	var wood := Color("9a6532")
	match data.style:
		WeaponData.Style.STAB:   # bıçak
			_rect(Rect2(-8, -3, 12, 6), wood)
			_poly([Vector2(4, -4.5), Vector2(28, 0), Vector2(4, 4.5)], metal)
			_rect(Rect2(2, -5, 3, 10), tier)
		WeaponData.Style.SWING:   # kılıç
			_rect(Rect2(-10, -3, 12, 6), wood)
			_rect(Rect2(1, -9, 5, 18), tier)
			_poly([Vector2(6, -4), Vector2(40, -3.5), Vector2(48, 0), Vector2(40, 3.5), Vector2(6, 4)], metal)
		WeaponData.Style.SMASH:   # balyoz
			_rect(Rect2(-8, -3, 40, 6), wood)
			_rect(Rect2(28, -15, 18, 30), dark)
			_rect(Rect2(28, -4, 18, 8), tier)
		WeaponData.Style.THRUST:   # mızrak
			_rect(Rect2(-18, -2.5, 70, 5), wood)
			_rect(Rect2(46, -4, 5, 8), tier)
			_poly([Vector2(50, -7), Vector2(68, 0), Vector2(50, 7)], metal)
		WeaponData.Style.SHOT:   # tabanca
			_rect(Rect2(-6, -1, 9, 13), wood)
			_rect(Rect2(-6, -7, 28, 9), dark)
			_rect(Rect2(-4, -6, 6, 4), tier)
		WeaponData.Style.SPREAD:   # pompalı
			_rect(Rect2(-24, -4, 16, 10), wood)
			_rect(Rect2(-10, -6, 48, 7), dark)
			_rect(Rect2(4, 1, 18, 5), wood)
			_rect(Rect2(-8, -5, 6, 5), tier)
		WeaponData.Style.AUTO:   # SMG
			_rect(Rect2(-6, -7, 28, 11), dark)
			_rect(Rect2(6, 3, 6, 12), dark)
			_rect(Rect2(22, -4, 9, 4), metal)
			_rect(Rect2(-4, -6, 6, 5), tier)
		WeaponData.Style.PIERCE:   # keskin nişancı
			_rect(Rect2(-26, -4, 16, 9), wood)
			_rect(Rect2(-12, -4, 70, 6), dark)
			_rect(Rect2(2, -12, 20, 6), Color("2f3440"))
			_rect(Rect2(-10, -3, 6, 4), tier)
		WeaponData.Style.EXPLOSIVE:   # roketatar
			_rect(Rect2(-20, -9, 56, 16), Color("6f8a3c"))
			_rect(Rect2(30, -11, 7, 20), dark)
			_rect(Rect2(-2, 6, 7, 10), dark)
			_rect(Rect2(-14, -8, 6, 14), tier)
	if _flash_timer > 0.0 and not data.is_melee():
		var m := _muzzle_length()
		_poly([Vector2(m, -7), Vector2(m + 18, 0), Vector2(m, 7)], Color("fff3a0"), false)


func _rect(r: Rect2, col: Color) -> void:
	draw_rect(r, col)
	draw_rect(r, OUTLINE, false, 2.5)


func _poly(pts: Array, col: Color, outlined: bool = true) -> void:
	var packed := PackedVector2Array(pts)
	draw_colored_polygon(packed, col)
	if outlined:
		packed.append(packed[0])
		draw_polyline(packed, OUTLINE, 2.5, true)
