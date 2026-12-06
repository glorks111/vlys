class_name Combat
extends RefCounted
## Savaş yardımcıları: hedef bulma, alan sorguları, hasar zarı, hasar uygulama.
## Düşman listesi Enemy.active üzerinden tutulur (grup sorgusu yok, her karede dizi oluşturulmaz).

static var _last_life_steal_ms: int = -100000   ## can çalma sınırlayıcı


## Menzildeki en yakın canlı düşman (yoksa null)
static func nearest_enemy(from: Vector2, max_range: float) -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e in Enemy.active:
		if not e.is_alive or e.phased:
			continue
		var reach := max_range + e.radius
		var d := from.distance_squared_to(e.global_position)
		if d < best_d and d <= reach * reach:
			best_d = d
			best = e
	return best


static func enemies_in_circle(center: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in Enemy.active:
		if e.is_alive and center.distance_to(e.global_position) <= r + e.radius:
			out.append(e)
	return out


## a→b doğru parçasına half_width'ten yakın düşmanlar (mızrak, delici atış)
static func enemies_in_segment(a: Vector2, b: Vector2, half_width: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in Enemy.active:
		if not e.is_alive:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(e.global_position, a, b)
		if closest.distance_to(e.global_position) <= half_width + e.radius:
			out.append(e)
	return out


## Yay şeklinde alan (kılıç savurma)
static func enemies_in_sector(origin: Vector2, dir: Vector2, r: float, half_angle: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in Enemy.active:
		if not e.is_alive:
			continue
		var to_e := e.global_position - origin
		var dist := to_e.length()
		if dist > r + e.radius:
			continue
		if dist < e.radius or absf(dir.angle_to(to_e)) <= half_angle:
			out.append(e)
	return out


## Hasarı hesaplar ve kritik zarını atar.
static func roll(base_amount: float, crit_chance: float, crit_multiplier: float) -> HitInfo:
	var info := HitInfo.new()
	info.is_crit = randf() < crit_chance
	var dmg := base_amount * (crit_multiplier if info.is_crit else 1.0)
	info.amount = maxi(1, roundi(dmg))
	return info


## Düşmana vurur; can çalmayı uygular. Düşman öldüyse true.
static func apply_hit(enemy: Enemy, info: HitInfo) -> bool:
	if enemy == null or not enemy.is_alive:
		return false
	# Zehir vuruştan önce bulaşır: tek vuruşta ölen zombi de zehri yanındakilere sıçratabilsin (Kimyager)
	for fx: HitEffect in info.effects:
		if fx is PoisonEffect:
			fx.try_apply(enemy)
	var killed := enemy.take_hit(info)
	if not killed:
		for fx: HitEffect in info.effects:
			if not fx is PoisonEffect:
				fx.try_apply(enemy)
	if info.life_steal_chance > 0.0 and randf() < info.life_steal_chance:
		# Çok isabetli silahlarla sınırsız iyileşme olmasın: en fazla aralık başına 1 can
		var now := Time.get_ticks_msec()
		if now - _last_life_steal_ms >= int(RunState.get_config().life_steal_interval * 1000.0):
			_last_life_steal_ms = now
			var player := Game.get_player()
			if player:
				player.heal(1.0)
	return killed


## Alan hasarı (roket, balyoz). Her düşman için ayrı kritik zarı.
static func explode(center: Vector2, radius: float, base_amount: float, crit_chance: float,
		crit_multiplier: float, knockback: float, life_steal_chance: float = 0.0, effects: Array = [],
		source: StringName = &"ranged") -> void:
	for e in enemies_in_circle(center, radius):
		var info := roll(base_amount, crit_chance, crit_multiplier)
		info.effects = effects
		info.source = source
		info.knockback = knockback
		info.direction = (e.global_position - center).normalized()
		info.life_steal_chance = life_steal_chance
		apply_hit(e, info)
	Fx.explosion(center, radius)
	Events.screen_shake_requested.emit(0.25, 0.2)
	if source != &"barrel":
		MapProp.hit_circle(center, radius)
