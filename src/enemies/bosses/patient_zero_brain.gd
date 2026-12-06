class_name PatientZeroBrain
extends BossBrain
## 20. dalga final boss'u: SIFIR HASTA (salgının başladığı hasta)
## Faz 1 (>%66): asit halkası + koşucu çağırma
## Faz 2 (<%66): dönen asit sarmalı, ayak izinde asit gölleri
## Faz 3 (<%33): hızlanır, zehirli patlama (büyük uyarılı daire), şişko + koşucu çağırır

enum S { WALK, SPIRAL, NOVA_WINDUP, SUMMON }

const NOVA_RADIUS := 230.0
const POOL_RULES := {"acid_pool": {"duration": 4.0, "damage": 2.0, "radius": 52.0}}

var _s: S = S.WALK
var _t: float = 0.0
var _cd: float = 2.0
var _spiral_angle: float = 0.0
var _shot_t: float = 0.0
var _pool_t: float = 0.0
var _attack_index: int = 0
var _nova_at: Vector2


func start() -> void:
	_cd = 2.0


func tick(delta: float, dir: Vector2, _dist: float, player: Player) -> Vector2:
	enemy.queue_redraw()   # aura nabzı
	var r := hp_ratio()
	if phase == 1 and r < 0.66:
		_set_phase(2)
	elif phase == 2 and r < 0.33:
		_set_phase(3)
	var spd := enemy.speed * (1.35 if phase == 3 else 1.0)
	if phase >= 2:
		_pool_t -= delta
		if _pool_t <= 0.0:
			_pool_t = 1.1 if phase == 2 else 0.8
			AcidPool.spawn(enemy.global_position + Vector2(0, enemy.radius * 0.5), POOL_RULES)
	_t -= delta
	match _s:
		S.WALK:
			_cd -= delta
			if _cd <= 0.0:
				_next_attack(player)
			return dir * spd
		S.SPIRAL:
			_shot_t -= delta
			while _shot_t <= 0.0:
				_shot_t += 0.07 if phase == 3 else 0.09
				_spiral_angle += 0.42
				enemy.fire_bullet(Vector2.from_angle(_spiral_angle), 0.75)
				enemy.fire_bullet(Vector2.from_angle(_spiral_angle + PI), 0.75)
			if _t <= 0.0:
				_end_attack()
			return dir * spd * 0.35
		S.NOVA_WINDUP:
			enemy.visual.flash = 0.4 + 0.4 * sin(_t * 30.0)
			enemy.queue_redraw()
			if _t <= 0.0:
				enemy.visual.flash = 0.0
				hit_player_in(_nova_at, NOVA_RADIUS, enemy.data.contact_damage * 1.5)
				Fx.explosion(_nova_at, NOVA_RADIUS)
				AcidPool.spawn(_nova_at, POOL_RULES)
				Events.screen_shake_requested.emit(0.5, 0.3)
				_end_attack()
			return Vector2.ZERO
		S.SUMMON:
			if _t <= 0.0:
				_end_attack()
			return Vector2.ZERO
	return dir * spd


func _set_phase(p: int) -> void:
	phase = p
	enemy.visual.main_color = Color("4f6b2f") if p == 2 else Color("6b2f4f")
	Fx.text(enemy.global_position + Vector2(0, -enemy.radius * 2.0), TranslationServer.translate("BOSS_PHASE").format({"n": p}), Color("8fe03a"), true)
	Events.screen_shake_requested.emit(0.4, 0.4)
	print("[Vlys] Boss faz %d: patient_zero" % p)
	_summon(p)


func _next_attack(player: Player) -> void:
	_attack_index += 1
	var pick := _attack_index % 3
	if phase == 1:
		if pick == 1:
			_ring(16)
			_end_attack()
		else:
			_summon(1)
	elif pick == 0 and phase == 3:
		_s = S.NOVA_WINDUP
		_t = 1.1
		_nova_at = player.global_position
	elif pick == 2:
		_summon(phase)
	else:
		_s = S.SPIRAL
		_t = 2.4
		_shot_t = 0.0
		_spiral_angle = randf() * TAU


func _end_attack() -> void:
	_s = S.WALK
	_cd = randf_range(1.6, 2.4) * (0.75 if phase == 3 else 1.0)


func _ring(n: int) -> void:
	var off := randf() * TAU
	for i in n:
		enemy.fire_bullet(Vector2.from_angle(off + TAU * float(i) / n), 1.0)


## Çevresine zombi çağırır (canlı düşman tavanına uyar)
func _summon(p: int) -> void:
	if Game.current == null or WaveManager.test_boss_only:   # CI testinde çağırma yok
		return
	var wm := Game.current.wave_manager
	var list: Array[StringName] = [&"runner", &"runner", &"runner", &"runner"]
	if p >= 3:
		list.append_array([&"fatty", &"fatty"])
	elif p == 2:
		list.append_array([&"spitter"])
	_s = S.SUMMON
	_t = 0.6
	enemy.visual.hit_flash(0.5)
	for i in list.size():
		if Enemy.active.size() >= wm.config.max_alive_enemies:
			break
		var data := wm.find_enemy(list[i])
		var pos := enemy.global_position + Vector2.from_angle(TAU * float(i) / list.size()) * (enemy.radius + 50.0)
		wm.spawn_enemy_now.call_deferred(data, pos)
	log_once("summon", "[Vlys] Boss zombi çağırdı")


func draw(ci: CanvasItem) -> void:
	if _s == S.NOVA_WINDUP:
		BossBrain.draw_warning(ci, to_local(_nova_at), NOVA_RADIUS, 1.0 - clampf(_t / 1.1, 0.0, 1.0), Color(0.55, 0.95, 0.2))
	# zehirli aura
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	ci.draw_arc(Vector2.ZERO, enemy.radius * 1.25, 0.0, TAU, 40, Color(0.55, 0.95, 0.2, 0.25 + 0.2 * pulse), 4.0, true)
