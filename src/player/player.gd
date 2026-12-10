class_name Player
extends CharacterBody2D
## Oyuncu: joystick (veya klavye) ile hareket, can, hasar alma.
## Statlar: Maks Can, Can Yenileme, Zırh, Kaçınma, Hareket Hızı, Toplama Menzili burada;
## hasar/kritik/saldırı hızı/menzil/can çalma silahlarda uygulanır.

@export_group("Hareket")
@export var base_move_speed: float = 330.0   ## piksel/sn (Hareket Hızı % ile çarpılır)
@export var acceleration: float = 3200.0     ## yüksek = daha keskin kontrol
@export var deceleration: float = 2600.0

@export_group("Çarpışma")
@export var hit_radius: float = 26.0         ## düşman teması / mermi isabeti için

@export_group("Can")
@export var base_max_hp: float = 15.0
@export var base_pickup_radius: float = 110.0

var stats: StatBlock = StatBlock.new()   ## toplam statlar (Aşama 5'te karakter + eşya + level-up)
var range_multiplier: float = 1.0        ## karakter kuralları (Aşama 8)
var melee_multiplier: float = 1.0
var ranged_multiplier: float = 1.0
var move_speed_pct: float = 0.0
var max_speed: float = 330.0       ## kamera ve animasyon bu değeri okur
var max_hp: float = 10.0
var hp: float = 10.0
var pickup_radius: float = 110.0
var is_dead: bool = false
var controls_enabled: bool = true
var god_mode: bool = false   ## yalnızca test (--god)
var auto_move: bool = false  ## yalnızca test (--auto): daire çizerek dolaşır
var bot_control: bool = false  ## denge botu (--balance=kite_smart) hareketi bot_dir'den alır
var bot_dir: Vector2 = Vector2.ZERO
var bot_abilities: bool = false  ## denge botu: ulti/kaçışı kendi kullanır
var _auto_t: float = 0.0
var joystick: VirtualJoystick

var character: CharacterData
var ability_state: Dictionary = {}   ## CharacterAbility -> çalışma durumu
var shield: float = 0.0              ## Doktor kalkanı: candan önce hasarı emer
var _invuln_timer: float = 0.0     ## darbe sonrası kısa dokunulmazlık
const REVIVE_INVULN := 3.0
var _revive_t: float = 0.0          ## canlanma dokunulmazlığı görseli
var _granted_timer: float = 0.0    ## kaçış/ulti/aşı dokunulmazlığı (her hasarı engeller)
var _contact_tokens: float = 2.0   ## kalabalık sınırı: her temas vuruşu 1 jeton harcar
var contact_attempts: int = 0      ## denge ölçümü: zombi temas denemesi / geçen vuruş
var contact_hits: int = 0
var damage_tag: String = ""            ## denge ölçümü: sıradaki hasarın kaynağı (çağıran ayarlar)
var damage_by_tag: Dictionary = {}      ## kaynak -> alınan hasar
var _regen_timer: float = 0.0
var speed_mult: float = 1.0          ## ulti vb. geçici hız çarpanı
var fire_rate_mult: float = 1.0      ## ulti: silah ateş hızı çarpanı
var actions: PlayerActions           ## öfke/ulti, kaçış, kombo
var leeches: int = 0                 ## üstüne yapışmış sülük sayısı (yavaşlatır)
var kill_stack_pct: float = 0.0      ## Tarikatçı: dalga içi öldürme hasar bonusu
var damage_mult_bonus: float = 1.0   ## Kan Ayini ultisi: ×2
var kill_heal: float = 0.0           ## Kan Ayini: öldürme başına iyileşme

@onready var visual: EntityVisual = $Visual
@onready var weapon_ring: WeaponRing = $WeaponRing


func _ready() -> void:
	add_to_group(&"player")
	actions = PlayerActions.new()
	add_child(actions)
	apply_character()
	refresh_stats()
	Events.weapons_changed.connect(rebuild_weapons)
	Events.stats_changed.connect(refresh_stats)
	Events.enemy_killed.connect(_on_enemy_killed)
	rebuild_weapons()


## RunState'teki silah listesinden halkayı yeniden kurar.
func rebuild_weapons() -> void:
	weapon_ring.rebuild(RunState.weapons, self)


## Seçili karakterin kurallarını ve görünümünü uygular.
func apply_character() -> void:
	character = RunState.get_character()
	range_multiplier = character.range_multiplier
	melee_multiplier = character.melee_damage_multiplier
	ranged_multiplier = character.ranged_damage_multiplier
	if visual is AdventurerVisual:
		(visual as AdventurerVisual).apply_character(character)


## Statları yeniden hesaplar: karakter + level-up kazanımları + eşyalar.
## Her seviye ayrıca +1 Maks Can verir.
func refresh_stats() -> void:
	stats = StatBlock.from_dict(RunState.stat_bonuses)
	if character:
		stats.add_block(character.stat_modifiers)
	stats.add_block(RunState.item_stats())
	stats.max_hp += MetaProgress.bonus_max_hp()          # Sığınak: Revir
	stats.hp_regen += MetaProgress.bonus_regen()         # Sığınak: Bahçe
	stats.damage_pct += MetaProgress.codex_damage_pct()  # Kod defteri ustalığı
	stats.damage_pct += MetaProgress.bonus_damage_pct()  # Market: Talim Alanı
	stats.luck += MetaProgress.bonus_luck()              # Market: Gözetleme Kulesi
	# Azalan getiri: tek stata yığmak sonsuza ölçeklenmesin (150 üstü %60, 250 üstü %35 etkili)
	stats.damage_pct = soft_cap(stats.damage_pct)
	stats.attack_speed_pct = soft_cap(stats.attack_speed_pct)
	var old_max := max_hp
	var hp_mult := character.max_hp_multiplier if character else 1.0
	hp_mult *= pow(0.75, RunState.item_tag_count("max_hp_075"))   # Kanlı Çanta (lanetli)
	hp_mult *= Weekly.hp_mult()   # haftalık: Cam Top
	max_hp = maxf(1.0, roundf((base_max_hp + stats.max_hp + RunState.level) * hp_mult))
	if max_hp > old_max:
		hp += max_hp - old_max   # maks can artınca mevcut can da artar
	hp = minf(hp, max_hp)
	move_speed_pct = stats.move_speed_pct
	pickup_radius = base_pickup_radius * maxf(1.0 + stats.pickup_range / 100.0, 0.2)
	if RunState.item_tag_count("auto_collect") > 0:   # Mıknatıslı Eldiven
		pickup_radius = 5000.0
	_recalculate_speed()
	Events.player_health_changed.emit(hp, max_hp)


## Zırh hasar çarpanı: 15 zırh = %50 azalma. Negatif zırh hasarı artırır.
static func armor_multiplier(armor: float) -> float:
	if armor >= 0.0:
		return 1.0 / (1.0 + armor / 15.0)
	return 1.0 - armor / 15.0


func _physics_process(delta: float) -> void:
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)
	_granted_timer = maxf(_granted_timer - delta, 0.0)
	if _revive_t > 0.0:
		_revive_t = maxf(_revive_t - delta, 0.0)
		visual.modulate.a = 1.0 if _revive_t <= 0.0 else (0.45 if fmod(_revive_t, 0.25) < 0.12 else 1.0)
		queue_redraw()
	var hps := RunState.get_config().contact_hits_per_second(RunState.wave)
	_contact_tokens = minf(_contact_tokens + hps * delta, maxf(hps, RunState.get_config().contact_burst))
	_tick_regen(delta)
	if controls_enabled and not is_dead and character:
		for a in character.abilities:
			a.tick(self, delta)

	var dir := get_input_direction() if (controls_enabled and not is_dead) else Vector2.ZERO
	var touching := _touching_zombies()
	var grab := 1.0 - minf(touching.size() * RunState.get_config().grab_slow_per_zombie, RunState.get_config().grab_slow_max)
	var target_velocity := dir * max_speed * speed_mult * maxf(0.4, 1.0 - 0.18 * leeches) * grab
	var rate := acceleration if dir != Vector2.ZERO else deceleration
	var dash := actions.dash_velocity() if actions else Vector2.ZERO
	if dash != Vector2.ZERO:
		velocity = dash   # kaçış kalabalığın içinden geçer
	else:
		velocity = velocity.move_toward(target_velocity, rate * delta)
		_body_block(touching)
	move_and_slide()
	var arena := Game.get_arena()
	if arena:
		global_position = arena.clamp_inside(global_position, hit_radius)

	visual.set_motion(velocity / maxf(max_speed, 1.0))
	if absf(velocity.x) > 8.0:
		visual.set_facing(velocity.x)


## Oyuncuya değen zombiler (kalabalık baskısı: yavaşlatma + gövde engeli)
func _touching_zombies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if is_dead:
		return out
	var pos := global_position
	for e in Enemy.active:
		if not e.is_alive or e.phased or e.attached or (e.brain and e.brain.is_airborne()):
			continue
		var reach := e.radius + hit_radius + 4.0
		if pos.distance_squared_to(e.global_position) <= reach * reach:
			out.append(e)
	return out


## Zombi gövdeleri yolu keser: hızın zombiye doğru olan bileşeni (kütleye göre) silinir.
## Kalabalığın arasından geçmek için boşluk bulmak ya da kaçış (dash) kullanmak gerekir.
func _body_block(touching: Array[Enemy]) -> void:
	if touching.is_empty():
		return
	var block := RunState.get_config().body_block
	for e in touching:
		var n := (e.global_position - global_position).normalized()
		var into := velocity.dot(n)
		if into > 0.0:
			velocity -= n * into * block * clampf(e.mass, 0.5, 1.0)


## Joystick > klavye (masaüstü/web testi için). Uzunluk 0..1 (analog).
func get_input_direction() -> Vector2:
	if bot_control:
		return bot_dir
	if auto_move:
		_auto_t += get_physics_process_delta_time()
		# boss varken ona 200 px mesafede yörüngeye gir (menzilli silahlar erişsin)
		if Game.current and not Game.current.wave_manager.bosses.is_empty():
			var b: Enemy = Game.current.wave_manager.bosses[0]
			if is_instance_valid(b) and b.is_alive:
				var to_b := b.global_position - global_position
				var d := to_b.length()
				var orbit := to_b.orthogonal().normalized()
				return (to_b.normalized() * clampf((d - 220.0) / 120.0, -1.0, 1.0) + orbit * 0.6).limit_length(1.0)
		return Vector2.from_angle(_auto_t * 0.7)
	var dir := Vector2.ZERO
	if joystick != null:
		dir = joystick.get_vector()
	if dir == Vector2.ZERO:
		dir = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return dir.limit_length(1.0)


func set_controls_enabled(value: bool) -> void:
	controls_enabled = value
	if joystick != null:
		joystick.enabled = value


func set_move_speed_pct(value: float) -> void:
	move_speed_pct = value
	_recalculate_speed()


func _recalculate_speed() -> void:
	max_speed = base_move_speed * maxf(1.0 + move_speed_pct / 100.0, 0.2)


## Can Yenileme: N puanda her (5 / (1 + (N-1)*0.45)) saniyede 1 can
func _tick_regen(delta: float) -> void:
	var regen := stats.hp_regen
	if regen <= 0.0 or is_dead or hp >= max_hp or RunState.item_tag_count("no_regen") > 0 or Weekly.no_regen() or (character and character.no_regen):
		_regen_timer = 0.0
		return
	_regen_timer += delta
	var interval := 5.0 / (1.0 + (regen - 1.0) * 0.45)
	if _regen_timer >= interval:
		_regen_timer -= interval
		heal(1.0)


## Yetenek olayları (Game çağırır)
func on_wave_start() -> void:
	if character:
		for a in character.abilities:
			a.on_wave_start(self)


func on_wave_end() -> void:
	set_shield(0.0)
	if actions:
		actions.on_wave_end()
	if character:
		for a in character.abilities:
			a.on_wave_end(self)


func _on_enemy_killed(enemy: Enemy, _pos: Vector2) -> void:
	if kill_heal > 0.0 and not is_dead:
		heal(kill_heal)
	if character and not is_dead:
		for a in character.abilities:
			a.on_enemy_killed(self, enemy)


func set_shield(value: float) -> void:
	shield = maxf(value, 0.0)
	queue_redraw()


func _draw() -> void:
	if _revive_t > 0.0:   # canlanma dokunulmazlığı: kalan süreyle küçülen altın halka
		var k := _revive_t / REVIVE_INVULN
		draw_arc(Vector2.ZERO, 52.0, -PI / 2.0, -PI / 2.0 + TAU * k, 48, Color(1.0, 0.84, 0.3, 0.9), 5.0, true)
		draw_circle(Vector2.ZERO, 50.0, Color(1.0, 0.84, 0.3, 0.10))
	if shield > 0.0:
		draw_arc(Vector2(0, 0), 46.0, 0.0, TAU, 40, Color(0.45, 0.8, 1.0, 0.75), 4.0, true)
		draw_circle(Vector2(0, 0), 44.0, Color(0.45, 0.8, 1.0, 0.12))


## Dalga başında çağrılır: canı tazeler (ya da kayıttan gelen canı uygular).
func reset_for_wave(start_hp: float = -1.0) -> void:
	refresh_stats()
	hp = max_hp if start_hp < 0.0 else minf(start_hp, max_hp)
	is_dead = false
	leeches = 0
	_invuln_timer = 0.0
	_granted_timer = 0.0
	_revive_t = 0.0
	visual.modulate.a = 1.0
	Events.player_health_changed.emit(hp, max_hp)


## Düşmandan gelen hasar (temas / mermi): Polis kalkanı önden geleni azaltır
func take_damage_from(amount: float, from: Vector2, crowd: bool = false) -> void:
	if character and character.front_guard > 0.0 and (from.x - global_position.x) * visual.facing > 0.0:
		amount *= 1.0 - character.front_guard
		DangerLog.once("guard", "[Vlys] Polis kalkanı hasarı azalttı")
	take_damage(amount, crowd)


const SOFT_CAP_A := 150.0
const SOFT_CAP_B := 250.0


static func soft_cap(x: float) -> float:
	if x <= SOFT_CAP_A:
		return x
	if x <= SOFT_CAP_B:
		return SOFT_CAP_A + (x - SOFT_CAP_A) * 0.6
	return SOFT_CAP_A + (SOFT_CAP_B - SOFT_CAP_A) * 0.6 + (x - SOFT_CAP_B) * 0.35


## Temas vuruşu şu an geçer mi? (dokunulmazlık / kalabalık sınırı). Geçmezse zombi kendi aralığını harcamaz, bekler.
func contact_ready() -> bool:
	return not is_dead and _invuln_timer <= 0.0 and _granted_timer <= 0.0 and _contact_tokens >= 1.0


func grant_invulnerability(t: float) -> void:
	_granted_timer = maxf(_granted_timer, t)


## crowd: zombi teması. Darbe sonrası dokunulmazlığı yok sayar (her zombi kendi aralığıyla vurur);
## bunun yerine saniyede en fazla contact_hits_per_second(dalga) vuruş geçer. Kaçış/ulti dokunulmazlığı engeller. Sarsıntı/titreşim yine darbe aralığıyla sınırlı.
func take_damage(amount: float, crowd: bool = false) -> void:
	var tag := damage_tag if damage_tag != "" else "diğer"   # her çağrıda tüketilir (engellense de)
	damage_tag = ""
	if is_dead or god_mode or amount <= 0.0 or _granted_timer > 0.0 or _invuln_timer > 0.0:
		return
	if crowd:
		contact_attempts += 1
		if _contact_tokens < 1.0:
			return   # bu saniyenin kalabalık sınırı doldu
		_contact_tokens -= 1.0
		contact_hits += 1
	var feedback := _invuln_timer <= 0.0
	_invuln_timer = RunState.get_config().contact_iframe(RunState.wave)   # her vuruştan sonra kısa dokunulmazlık (grup art arda vurur)
	if randf() * 100.0 < stats.get_capped(&"dodge"):
		Fx.text(global_position + Vector2(0, -60), tr("HUD_DODGE"), Color("9fd8ff"))
		return
	amount = maxf(1.0, roundf(amount * armor_multiplier(stats.armor)))
	if shield > 0.0:
		var absorbed := minf(shield, amount)
		set_shield(shield - absorbed)
		amount -= absorbed
		if amount <= 0.0:
			Fx.text(global_position + Vector2(0, -60), "-%d" % int(absorbed), Color("9fd8ff"))
			return
	hp = maxf(hp - amount, 0.0)
	damage_by_tag[tag] = float(damage_by_tag.get(tag, 0.0)) + amount
	visual.hit_flash()
	Fx.text(global_position + Vector2(0, -60), "-%d" % int(amount), Color("ff4f5e"), true)
	Events.player_damaged.emit(amount)
	if actions:
		actions.on_damaged()
	Events.player_health_changed.emit(hp, max_hp)
	if feedback:
		Events.screen_shake_requested.emit(0.35, 0.25)
		Settings.vibrate(40)
	if hp <= 0.0 and not RunState.revive_used and RunState.item_tag_count("revive30") > 0:
		RunState.revive_used = true   # Zombi Aşısı: bir kez %30 canla kalk
		hp = maxf(1.0, roundf(max_hp * 0.3))
		_granted_timer = 2.0
		Fx.text(global_position + Vector2(0, -90), tr("ITEM_VACCINE_PROC"), Color("7ad07a"), true)
		Events.player_health_changed.emit(hp, max_hp)
		print("[Vlys] Zombi Aşısı: yeniden kalkıldı")
		return
	if hp <= 0.0:
		is_dead = true
		Events.player_died.emit()


## Reklamla canlanma: canın bir kısmıyla kalk, etraftaki zombileri it, kısa dokunulmazlık
func revive(frac: float = 0.5) -> void:
	is_dead = false
	hp = maxf(1.0, roundf(max_hp * frac))
	_granted_timer = REVIVE_INVULN   # canlanınca 3 sn dokunulmaz (altın halka + yanıp sönme)
	_revive_t = REVIVE_INVULN
	_invuln_timer = 0.0
	leeches = 0
	for e in Enemy.active:
		var d := e.global_position - global_position
		if d.length() < 340.0:
			e.push(d.normalized() * 700.0 if d.length() > 1.0 else Vector2.RIGHT * 700.0)
	Fx.text(global_position + Vector2(0, -90), TranslationServer.translate("AD_REVIVED"), Color("7ad07a"), true)
	Events.screen_shake_requested.emit(0.5, 0.3)
	Events.player_health_changed.emit(hp, max_hp)
	print("[Vlys] Reklamla canlanıldı | can: %d/%d" % [int(hp), int(max_hp)])


func heal(amount: float) -> void:
	if is_dead or hp >= max_hp:
		return
	if character:
		amount *= character.heal_multiplier
	amount *= float(RunState.danger_rules().get("heal_mult", 1.0))   # Tehlike 8: Son Gün
	var before := hp
	hp = minf(hp + amount, max_hp)
	Fx.text(global_position + Vector2(0, -60), "+%s" % _fmt_heal(hp - before), Color("6fe08a"))
	Events.player_health_changed.emit(hp, max_hp)


func _fmt_heal(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
