class_name BossBrain
extends RefCounted
## Boss yapay zekâsının tabanı. Enemy (behavior = BOSS) her fizik karesinde update() çağırır,
## _draw içinde draw_all() ile uyarı çizimleri yapılır (düşmanın yerel koordinatlarında).
## Yeni boss = bu sınıftan türet + EnemyData.boss_kind + BossBrain.create'e ekle.
##
## Ortak kurallar: her saldırıdan TELEGRAPH (1 sn) önce yerde kırmızı uyarı alanı çizilir.
## Ortak parçalar: dönen satırlar (bumerang), kemik kalkan (mermi engeller), uyarılı zombi çağırma,
## sonsuz mod mutasyonları (hızlı, zehirli iz, kemik zırh, yenilenme, kan öfkesi).

const TELEGRAPH := 1.0
const WARN := Color(1.0, 0.22, 0.2)

## Kemik kalkanı olan canlı boss'lar (oyuncu mermileri buna bakar)
static var shielded: Array[BossBrain] = []

var enemy: Enemy
var phase: int = 1
var enraged: bool = false
var is_clone: bool = false
var name_key: String = ""            ## boşsa EnemyData.name_key (mutant adı)
var mutations: Array = []            ## sonsuz mod: [&"haste", &"toxic", &"bone", &"regen", &"frenzy"]

# Dönen satırlar: {pos, dir, dist, max, back, cd, spin}
var _cleavers: Array = []
# Kemik kalkan: {a, hp, regrow}
var _bones: Array = []
var _bone_angle: float = 0.0
var _bone_regrow_time: float = 7.0
# Uyarılı çağırma: {at: Array[Vector2], id, t}
var _summons: Array = []
var _trail_t: float = 0.0
var _bone_throw_t: float = 5.0
var _last_hp: float = 0.0


static func create(kind: StringName, e: Enemy) -> BossBrain:
	var b: BossBrain
	match kind:
		&"tanker": b = TankerBrain.new()
		&"bile": b = BileBrain.new()
		&"butcher": b = ButcherBrain.new()
		&"mother": b = MotherBrain.new()
		&"apex": b = ApexBrain.new()
		&"hive": b = HiveBrain.new()
		&"shade": b = ShadeBrain.new()
		&"rottank": b = RotTankBrain.new()
		_: b = TankerBrain.new()
	b.enemy = e
	b.start()
	return b


## Oyuncu mermisi bir kemiğe çarptı mı? (çarptıysa kemik hasar alır)
static func blocks_projectile(pos: Vector2) -> bool:
	for i in range(shielded.size() - 1, -1, -1):
		var b := shielded[i]
		if not is_instance_valid(b.enemy) or not b.enemy.is_alive:
			shielded.remove_at(i)
			continue
		if b._block_at(pos):
			return true
	return false


func start() -> void:
	pass


## Sonsuz mod: mutasyonları ve mutant adını uygular (doğduktan hemen sonra)
func apply_mutations(muts: Array, p_name_key: String) -> void:
	mutations = muts
	if p_name_key != "":
		name_key = p_name_key
	if muts.is_empty():
		return
	enemy.visual.main_color = enemy.visual.main_color.lerp(Color("7a2aa0"), 0.45)
	if has_mut(&"bone"):
		add_bones(4, enemy.radius + 34.0)
	print("[Vlys] Mutant boss: %s | mutasyonlar: %s" % [enemy.data.id, ", ".join(muts.map(func(m: StringName) -> String: return String(m)))])


func has_mut(m: StringName) -> bool:
	return m in mutations


## Görünen ad (HUD can barı): "KANLI ŞEF · Hızlı · Zehirli"
func display_name() -> String:
	var n := TranslationServer.translate(name_key if name_key != "" else enemy.data.name_key)
	if is_clone:
		n += " " + TranslationServer.translate("BOSS_CLONE")
	for m: StringName in mutations:
		n += " · " + TranslationServer.translate("MUT_" + String(m).to_upper())
	return n


## Hız ve bekleme süresi çarpanları (mutasyon + öfke)
func speed_mult() -> float:
	var m := 1.0
	if has_mut(&"haste"):
		m *= 1.25
	if has_mut(&"frenzy") and hp_ratio() < 0.5:
		m *= 1.3
	return m


func cd_mult() -> float:
	var m := 1.0
	if has_mut(&"haste"):
		m *= 0.75
	if has_mut(&"frenzy") and hp_ratio() < 0.5:
		m *= 0.8
	return m


## Enemy her fizik karesinde çağırır: ortak parçalar + alt sınıfın tick'i
func update(delta: float, dir: Vector2, dist: float, player: Player) -> Vector2:
	_tick_common(delta, player)
	enemy.queue_redraw()
	return tick(delta, dir, dist, player) * speed_mult()


## Alt sınıf: hareket vektörünü döndürür
func tick(_delta: float, dir: Vector2, _dist: float, _player: Player) -> Vector2:
	return dir * enemy.speed


## Alt sınıf çizimi (uyarılar); ortak parçalar draw_all'da
func draw(_ci: CanvasItem) -> void:
	pass


func draw_all(ci: CanvasItem) -> void:
	for s in _summons:
		for at: Vector2 in s["at"]:
			draw_warning(ci, to_local(at), 46.0, 1.0 - clampf(s["t"] / TELEGRAPH, 0.0, 1.0), Color(1.0, 0.55, 0.15))
	draw(ci)
	_draw_bones(ci)
	_draw_cleavers(ci)
	if not mutations.is_empty():
		_draw_mutations(ci)


## Her mutasyonun görünür işareti: hızlı = kırmızı hız izi, zehirli = yeşil hale + kabarcık,
## yenilenme = yeşil artı nabzı, kan öfkesi = alevler (yarı canın altında büyür). Kemik zırh kemiklerle görünür.
func _draw_mutations(ci: CanvasItem) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var r := enemy.radius
	var pulse := 0.5 + 0.5 * sin(t * 6.0)
	ci.draw_arc(Vector2.ZERO, r * 1.3, 0.0, TAU, 40, Color(0.75, 0.3, 1.0, 0.2 + 0.2 * pulse), 3.0, true)
	if has_mut(&"toxic"):
		ci.draw_circle(Vector2(0, r * 0.3), r * 1.15, Color(0.45, 0.9, 0.2, 0.10 + 0.06 * pulse))
		for i in 5:
			var a := t * 0.9 + TAU * i / 5.0
			var y := -fmod(t * 30.0 + i * 13.0, r * 1.4)
			ci.draw_circle(Vector2(cos(a) * r * 0.8, r * 0.5 + y), 4.0 + 2.0 * sin(a + t), Color(0.55, 1.0, 0.3, 0.55))
	if has_mut(&"haste"):
		var back := -enemy.visual.facing
		for i in 3:
			var y := (float(i) - 1.0) * r * 0.45
			var ln := r * (0.9 + 0.3 * sin(t * 12.0 + i))
			ci.draw_line(Vector2(back * r * 0.7, y), Vector2(back * (r * 0.7 + ln), y), Color(1.0, 0.25, 0.2, 0.55), 4.0, true)
	if has_mut(&"regen"):
		var k := fmod(t * 0.8, 1.0)
		var at := Vector2(r * 0.6, -r * 1.6 - k * 30.0)
		var col := Color(0.4, 1.0, 0.45, 1.0 - k)
		ci.draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), col, 5.0)
		ci.draw_line(at + Vector2(0, -8), at + Vector2(0, 8), col, 5.0)
	if has_mut(&"frenzy"):
		var n := 7 if hp_ratio() < 0.5 else 4
		var h := (1.6 if hp_ratio() < 0.5 else 0.9) * r * 0.35
		for i in n:
			var a := PI + PI * (float(i) + 0.5) / n
			var base := Vector2(cos(a) * r * 0.95, sin(a) * r * 0.7 + r * 0.2)
			var flick := 0.7 + 0.3 * sin(t * 18.0 + i * 1.7)
			var tip := base + Vector2(0, -h * flick)
			ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-6, 0), tip, base + Vector2(6, 0)]), Color(1.0, 0.45, 0.1, 0.75))
			ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-3, 0), base + Vector2(0, -h * flick * 0.6), base + Vector2(3, 0)]), Color(1.0, 0.85, 0.3, 0.85))


## Uyarı alanları (dünya koordinatı, Vector3(x, y, yarıçap)): denge botu bunlardan kaçar (insan gibi)
func threats() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for c in _cleavers:
		var cp: Vector2 = c["pos"]
		out.append(Vector3(cp.x, cp.y, 60.0))
	_threats(out)
	return out


func _threats(_out: Array[Vector3]) -> void:
	pass


## Şerit uyarısını dairelerle örnekler
func lane_threats(out: Array[Vector3], from: Vector2, dir: Vector2, length: float, width: float) -> void:
	var step := maxf(width * 0.5, 30.0)
	var d := 0.0
	while d <= length:
		var p := from + dir * d
		out.append(Vector3(p.x, p.y, width * 0.5 + 20.0))
		d += step


## Aldığı hasar çarpanı (ör. sersemken fazla)
func damage_taken_mult() -> float:
	return 1.0


## Havadayken dokunma hasarı vermez (sıçrama)
func is_airborne() -> bool:
	return false


func hp_ratio() -> float:
	return enemy.hp / maxf(enemy.max_hp, 1.0)


func to_local(world: Vector2) -> Vector2:
	return world - enemy.global_position


func log_once(key: String, msg: String) -> void:
	DangerLog.once(key + str(enemy.get_instance_id()), msg)


## Öfke: kırmızı parlar (alt sınıflar çağırır)
func enrage(tag: String) -> void:
	if enraged:
		return
	enraged = true
	phase = 2
	enemy.visual.main_color = enemy.visual.main_color.lerp(Color("c8202a"), 0.6)
	Fx.text(enemy.global_position + Vector2(0, -enemy.radius * 2.0), TranslationServer.translate("BOSS_ENRAGED"), Color("ff4f5e"), true)
	Events.screen_shake_requested.emit(0.4, 0.4)
	Sfx.play(&"scream", 0.0, 0.7)
	print("[Vlys] Boss öfkelendi: %s" % tag)


func on_removed() -> void:
	shielded.erase(self)
	_cleavers.clear()
	_summons.clear()


# ---------------- Ortak ----------------

func _tick_common(delta: float, player: Player) -> void:
	if _last_hp <= 0.0:
		_last_hp = enemy.hp
	if has_mut(&"regen") and enemy.hp < enemy.max_hp:
		enemy.hp = minf(enemy.hp + enemy.max_hp * 0.006 * delta, enemy.max_hp)
	if has_mut(&"toxic"):
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.9
			AcidPool.spawn(enemy.global_position + Vector2(0, enemy.radius * 0.5), {"acid_pool": {"duration": 4.0, "damage": 2.0, "radius": 50.0}})
	if has_mut(&"frenzy") and hp_ratio() < 0.5 and not enraged:
		enrage(String(enemy.data.id))
	if has_mut(&"bone") and player and not player.is_dead:   # kemik zırh: ara ara 3 kemik fırlatır (bumerang)
		_bone_throw_t -= delta
		if _bone_throw_t <= 0.0:
			_bone_throw_t = 7.0 * cd_mult()
			var d := (player.global_position - enemy.global_position).normalized()
			throw_cleavers([d, d.rotated(0.35), d.rotated(-0.35)], 430.0, 520.0)
			log_once("bone_throw", "[Vlys] Mutant boss kemik fırlattı")
	_tick_bones(delta)
	_tick_cleavers(delta, player)
	_tick_summons(delta)


## Uyarılı daire (telegraph) çizimi: k = 0..1 dolma oranı
static func draw_warning(ci: CanvasItem, at: Vector2, r: float, k: float, col: Color = WARN) -> void:
	ci.draw_circle(at, r, Color(col, 0.12 + 0.10 * k))
	ci.draw_arc(at, r, 0.0, TAU, 48, Color(col, 0.8), 3.0, true)
	ci.draw_circle(at, r * k, Color(col, 0.25))


## Uyarılı şerit (hücum yolu): from yerel, yön ve uzunluk
static func draw_lane(ci: CanvasItem, from: Vector2, dir: Vector2, length: float, width: float, k: float) -> void:
	var to := from + dir * length
	ci.draw_line(from, to, Color(WARN, 0.16 + 0.12 * k), width, true)
	ci.draw_line(from, from + dir * length * k, Color(WARN, 0.28), width, true)
	var n := dir.orthogonal() * width * 0.5
	ci.draw_line(from + n, to + n, Color(WARN, 0.85), 3.0, true)
	ci.draw_line(from - n, to - n, Color(WARN, 0.85), 3.0, true)


## Daire içindeki oyuncuya hasar
func hit_player_in(at: Vector2, r: float, damage: float) -> bool:
	var p := Game.get_player()
	if p and not p.is_dead and p.global_position.distance_to(at) < r + p.hit_radius:
		p.damage_tag = "boss"
		p.take_damage(damage * enemy.damage_multiplier())
		return true
	return false


## from noktasından dir yönünde arena kenarına kadar olan mesafe
func distance_to_edge(from: Vector2, dir: Vector2, margin: float) -> float:
	var arena := Game.get_arena()
	if arena == null:
		return 600.0
	var r := arena.get_rect().grow(-margin)
	var t := INF
	if dir.x > 0.001:
		t = minf(t, (r.end.x - from.x) / dir.x)
	elif dir.x < -0.001:
		t = minf(t, (r.position.x - from.x) / dir.x)
	if dir.y > 0.001:
		t = minf(t, (r.end.y - from.y) / dir.y)
	elif dir.y < -0.001:
		t = minf(t, (r.position.y - from.y) / dir.y)
	return clampf(t, 0.0, 3000.0)


func ring(n: int, speed_mult: float = 1.0, offset: float = -1.0) -> void:
	var off := randf() * TAU if offset < 0.0 else offset
	for i in n:
		enemy.fire_bullet(Vector2.from_angle(off + TAU * float(i) / n), speed_mult)


# ---------------- Uyarılı çağırma ----------------

## TELEGRAPH sonra verilen noktalarda zombi doğar (canlı düşman tavanına ve CI testine uyar)
func summon(id: StringName, points: Array) -> void:
	if Game.current == null or WaveManager.test_boss_only:   # CI testinde çağırma yok
		return
	_summons.append({"at": points, "id": id, "t": TELEGRAPH})


func summon_ring(id: StringName, n: int, dist: float) -> void:
	var pts: Array = []
	var off := randf() * TAU
	var arena := Game.get_arena()
	for i in n:
		var p := enemy.global_position + Vector2.from_angle(off + TAU * float(i) / n) * dist
		pts.append(arena.clamp_inside(p, 40.0) if arena else p)
	summon(id, pts)


func _tick_summons(delta: float) -> void:
	for i in range(_summons.size() - 1, -1, -1):
		var s: Dictionary = _summons[i]
		s["t"] = float(s["t"]) - delta
		if s["t"] > 0.0:
			continue
		_summons.remove_at(i)
		var wm := Game.current.wave_manager if Game.current else null
		if wm == null:
			continue
		var data := wm.find_enemy(s["id"])
		for at: Vector2 in s["at"]:
			if Enemy.active.size() >= wm.config.max_alive_enemies:
				break
			wm.spawn_enemy_now(data, at)
		RingFx.spawn(enemy.global_position, enemy.radius * 2.0, Color(1.0, 0.55, 0.15))
		log_once("summon", "[Vlys] Boss zombi çağırdı: %s" % s["id"])


# ---------------- Dönen satırlar (bumerang) ----------------

func throw_cleavers(dirs: Array, reach: float, speed: float = 640.0) -> void:
	for d: Vector2 in dirs:
		_cleavers.append({"pos": enemy.global_position, "dir": d, "dist": 0.0, "max": reach, "back": false, "cd": 0.0, "spin": randf() * TAU, "speed": speed})
	Sfx.play(&"swing", 0.0, 0.6)
	log_once("cleaver", "[Vlys] Boss satır fırlattı")


func cleavers_out() -> bool:
	return not _cleavers.is_empty()


func _tick_cleavers(delta: float, player: Player) -> void:
	for i in range(_cleavers.size() - 1, -1, -1):
		var c: Dictionary = _cleavers[i]
		var spd: float = c["speed"]
		c["spin"] = float(c["spin"]) + delta * 18.0
		c["cd"] = float(c["cd"]) - delta
		if not c["back"]:
			var step: Vector2 = c["dir"] * spd * delta
			c["pos"] = (c["pos"] as Vector2) + step
			c["dist"] = float(c["dist"]) + step.length()
			var arena := Game.get_arena()
			if float(c["dist"]) >= float(c["max"]) or (arena and not arena.get_rect().has_point(c["pos"])):
				c["back"] = true
		else:
			var to_boss := enemy.global_position - (c["pos"] as Vector2)
			if to_boss.length() < enemy.radius:
				_cleavers.remove_at(i)
				continue
			c["pos"] = (c["pos"] as Vector2) + to_boss.normalized() * spd * 1.15 * delta
		if player and not player.is_dead and float(c["cd"]) <= 0.0 and (c["pos"] as Vector2).distance_to(player.global_position) < 26.0 + player.hit_radius:
			c["cd"] = 0.6
			player.damage_tag = "boss"
			player.take_damage_from(enemy.data.projectile_damage * enemy.damage_multiplier(), c["pos"])


func _draw_cleavers(ci: CanvasItem) -> void:
	for c in _cleavers:
		var p := to_local(c["pos"])
		var a: float = c["spin"]
		var pts := PackedVector2Array([Vector2(-16, -12), Vector2(18, -12), Vector2(18, 10), Vector2(-16, 10)])
		var hand := PackedVector2Array([Vector2(-16, -3), Vector2(-30, -3), Vector2(-30, 3), Vector2(-16, 3)])
		var xf := Transform2D(a, p)
		ci.draw_colored_polygon(xf * hand, Color("5a3a22"))
		ci.draw_colored_polygon(xf * pts, Color("d8dce2"))
		var edge := xf * PackedVector2Array([Vector2(18, -12), Vector2(18, 10)])
		ci.draw_line(edge[0], edge[1], Color(1, 1, 1), 2.0)
		var outline := xf * PackedVector2Array([Vector2(-16, -12), Vector2(18, -12), Vector2(18, 10), Vector2(-16, 10), Vector2(-16, -12)])
		ci.draw_polyline(outline, Color("1c1418"), 2.5, true)


# ---------------- Kemik kalkan ----------------

func add_bones(n: int, orbit: float) -> void:
	_bones.clear()
	for i in n:
		_bones.append({"a": TAU * float(i) / n, "hp": 6, "regrow": 0.0, "r": orbit})
	if not shielded.has(self):
		shielded.append(self)


func _tick_bones(delta: float) -> void:
	if _bones.is_empty():
		return
	_bone_angle += delta * 1.7
	for b in _bones:
		if int(b["hp"]) <= 0:
			b["regrow"] = float(b["regrow"]) - delta
			if float(b["regrow"]) <= 0.0:
				b["hp"] = 6


func _bone_pos(b: Dictionary) -> Vector2:
	return enemy.global_position + Vector2.from_angle(_bone_angle + float(b["a"])) * float(b["r"])


func _block_at(pos: Vector2) -> bool:
	for b in _bones:
		if int(b["hp"]) > 0 and _bone_pos(b).distance_to(pos) < 26.0:
			b["hp"] = int(b["hp"]) - 1
			if int(b["hp"]) <= 0:
				b["regrow"] = _bone_regrow_time
				Fx.text(_bone_pos(b), TranslationServer.translate("BOSS_BONE_BROKEN"), Color("e8e0c8"))
				log_once("bone", "[Vlys] Kemik kalkan kırıldı")
			log_once("block", "[Vlys] Kemik kalkan mermiyi engelledi")
			return true
	return false


func _draw_bones(ci: CanvasItem) -> void:
	for b in _bones:
		if int(b["hp"]) <= 0:
			continue
		var p := to_local(_bone_pos(b))
		var ang := _bone_angle + float(b["a"]) + PI * 0.5
		var d := Vector2.from_angle(ang) * 15.0
		var dmg := 1.0 - float(b["hp"]) / 6.0
		var col := Color("efe6cc").lerp(Color("9a8a6a"), dmg)
		ci.draw_line(p - d, p + d, Color("1c1418"), 12.0, true)
		ci.draw_line(p - d, p + d, col, 8.0, true)
		for e in [p - d, p + d]:
			ci.draw_circle(e + d.orthogonal().normalized() * 4.0, 5.5, Color("1c1418"))
			ci.draw_circle(e - d.orthogonal().normalized() * 4.0, 5.5, Color("1c1418"))
			ci.draw_circle(e + d.orthogonal().normalized() * 4.0, 4.0, col)
			ci.draw_circle(e - d.orthogonal().normalized() * 4.0, 4.0, col)
