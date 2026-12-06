class_name RunEvents
extends Node2D
## Run olayları ve harita etkileşimi (Game'in çocuğu, dünya katmanında):
##  - Sahne nesneleri: patlayan variller, terk edilmiş arabalar (her dalga başında yeniden dizilir)
##  - Sokak lambaları + ELEKTRİK KESİNTİSİ (kısa karanlık, lamba ışığı güvenli bölge)
##  - KANALİZASYON: rögarlardan zombi çıkışı, oyuncu rögarı kapatabilir
##  - Dalga ortası olay: İKMAL PARAŞÜTÜ / YARALI HAYATTA KALAN / İŞARET FİŞEĞİ / ELEKTRİK KESİNTİSİ
##  - KAN AYI dalgası: zombiler hızlı ve dayanıklı, malzeme ×2
##  - LANETLİ DALGA teklifi: dalga başında risk/ödül seçimi
## Test: --events-test (tüm olayları kısa aralıklarla tetikler)

enum Kind { NONE, SUPPLY, WOUNDED, FLARE, OUTAGE }

const OUTAGE_TIME := 12.0

static var current: RunEvents
static var test_all: bool = false
static var no_offers: bool = false   ## test koşusu: lanetli dalga teklifi gösterme (--events-test hariç)

var arena: Arena
var lights: StreetLights
var sewers: SewerSystem
var blood_moon: bool = false
var cursed: bool = false
var _overlay: CanvasLayer
var _overlay_rect: ColorRect
var _queue: Array = []          ## [{kind, at}] dalga süresinden kalan saniyeye göre değil, geçen süreye göre
var _elapsed: float = 0.0
var _outage_t: float = 0.0
var _running: bool = false


static func give_random_item(max_rarity: int) -> ItemData:
	var pool: Array[ItemData] = []
	for it in ItemDB.all():
		if it.rarity > max_rarity or not Achievements.is_item_unlocked(String(it.id)):
			continue
		if it.max_count > 0 and int(RunState.items.get(String(it.id), 0)) >= it.max_count:
			continue
		if "cursed" in it.tags:
			continue
		pool.append(it)
	if pool.is_empty():
		return null
	var pick := pool[RunState.rng.randi() % pool.size()]
	RunState.add_item(String(pick.id))
	return pick


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	Enemy.lure = null
	Enemy.light_slow = null


func setup(p_arena: Arena) -> void:
	arena = p_arena
	lights = StreetLights.new()
	lights.points = arena.light_points
	lights.forest = arena.style() == MapTheme.Style.FOREST
	add_child(lights)
	sewers = SewerSystem.new()
	sewers.points = arena.manhole_points
	add_child(sewers)
	_overlay = CanvasLayer.new()
	_overlay.layer = 4
	_overlay_rect = ColorRect.new()
	_overlay_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_rect.color = Color(0.6, 0.0, 0.05, 0.0)
	_overlay.add_child(_overlay_rect)
	add_child(_overlay)


# ---------------- Lanetli dalga teklifi ----------------

func wants_curse_offer(wave: int) -> bool:
	if test_all:
		return wave == RunState.wave
	if no_offers:
		return false
	var cfg := RunState.get_config()
	return wave >= 3 and not cfg.is_boss_wave(wave) and RunState.rng.randf() < 0.22


## Teklifi gösterir; kabul edildiyse true
func ask_curse(ui_parent: Node, auto: bool) -> bool:
	if auto:
		print("[Vlys] Lanetli dalga kabul edildi (otomatik)")
		return true
	var offer := CursedOffer.new()
	ui_parent.add_child(offer)
	var accepted: bool = await offer.chosen
	offer.queue_free()
	if accepted:
		print("[Vlys] Lanetli dalga kabul edildi")
	return accepted


# ---------------- Dalga akışı ----------------

func on_wave_start(wave: int, accepted_curse: bool) -> void:
	_running = true
	_elapsed = 0.0
	_queue.clear()
	cursed = accepted_curse
	_spawn_props(wave)
	var cfg := RunState.get_config()
	var boss := cfg.is_boss_wave(wave)
	var night := RunState.get_danger().is_night(wave)
	var rng := RunState.rng
	blood_moon = test_all or (not boss and wave >= 5 and (wave % 7 == 0 or rng.randf() < 0.06))
	var wm := Game.current.wave_manager
	wm.event_hp_mult = 1.0
	wm.event_speed_mult = 1.0
	wm.event_spawn_mult = 1.0
	RunState.event_material_bonus = 0.0
	if blood_moon:
		wm.event_hp_mult *= 1.15
		wm.event_speed_mult *= 1.15
		wm.event_spawn_mult *= 1.3
		RunState.event_material_bonus += 1.0
		Game.current.hud.announce(tr("EVT_BLOOD_MOON"), Color("ff3a3a"))
		print("[Vlys] Kan ayı | dalga: %d" % wave)
	if cursed:
		wm.event_hp_mult *= 1.35
		wm.event_spawn_mult *= 1.3
		RunState.event_material_bonus += 0.75
		if not blood_moon:
			Game.current.hud.announce(tr("EVT_CURSED"), Color("b05aff"))
	sewers.start(wave)
	if test_all:
		_queue = [{"kind": Kind.SUPPLY, "at": 2.0}, {"kind": Kind.WOUNDED, "at": 4.0},
			{"kind": Kind.FLARE, "at": 6.0}, {"kind": Kind.OUTAGE, "at": 8.0}]
		sewers.force_eruption(3.0)
		return
	if boss or wave < 2:
		return
	if rng.randf() < 0.6:
		var options := [Kind.SUPPLY, Kind.SUPPLY, Kind.SUPPLY]
		if wave >= 3:
			options += [Kind.WOUNDED, Kind.WOUNDED]
		if wave >= 4:
			options += [Kind.FLARE, Kind.FLARE]
			if not night:
				options += [Kind.OUTAGE, Kind.OUTAGE]
		var dur := cfg.wave_duration(wave)
		_queue.append({"kind": options[rng.randi() % options.size()], "at": rng.randf_range(6.0, maxf(dur * 0.5, 8.0))})


func on_wave_end() -> void:
	_running = false
	_queue.clear()
	_end_outage()
	sewers.stop()
	MapProp.clear_all()
	for c in get_children():
		if c is SupplyCrate or c is WoundedSurvivor or c is RescueFlare:
			c.queue_free()
	Enemy.lure = null
	blood_moon = false
	if cursed:
		cursed = false
		var it := give_random_item(GameConst.Rarity.EPIC)
		if it:
			Fx.text(Game.get_player().global_position + Vector2(0, -90), "+" + tr(it.name_key), Color("b05aff"), true)
		print("[Vlys] Lanetli dalga ödülü")
	RunState.event_material_bonus = 0.0


func _process(delta: float) -> void:
	var target_a := 0.16 if blood_moon else 0.0
	_overlay_rect.color.a = move_toward(_overlay_rect.color.a, target_a, delta * 0.3)
	_overlay.visible = _overlay_rect.color.a > 0.001
	if not _running:
		return
	_elapsed += delta
	for i in range(_queue.size() - 1, -1, -1):
		if _elapsed >= float(_queue[i]["at"]):
			var k: int = _queue[i]["kind"]
			_queue.remove_at(i)
			_trigger(k)
	if _outage_t > 0.0:
		_outage_t -= delta
		if _outage_t <= 0.0:
			_end_outage()


# ---------------- Olaylar ----------------

func _event_point(min_d: float, max_d: float) -> Vector2:
	var p := Game.get_player().global_position
	for i in 10:
		var q := arena.clamp_inside(p + Vector2.from_angle(randf() * TAU) * randf_range(min_d, max_d), 120.0)
		if q.distance_to(p) > min_d * 0.7:
			return q
	return arena.clamp_inside(p + Vector2(min_d, 0), 120.0)


func _trigger(kind: int) -> void:
	var hud := Game.current.hud
	match kind:
		Kind.SUPPLY:
			var c := SupplyCrate.new()
			c.auto_open = test_all
			add_child(c)
			c.global_position = _event_point(300.0, 600.0)
			hud.announce(tr("EVT_SUPPLY"), Color("7ad07a"), c)
			print("[Vlys] İkmal paraşütü")
		Kind.WOUNDED:
			var w := WoundedSurvivor.new()
			add_child(w)
			w.global_position = _event_point(250.0, 450.0)
			hud.announce(tr("EVT_SURVIVOR"), Color("6ab8ff"), w)
			print("[Vlys] Yaralı hayatta kalan")
		Kind.FLARE:
			var f := RescueFlare.new()
			f.auto = test_all
			add_child(f)
			f.global_position = _event_point(250.0, 500.0)
			hud.announce(tr("EVT_FLARE"), Color("ff6a4a"), f)
			print("[Vlys] İşaret fişeği düştü")
		Kind.OUTAGE:
			_start_outage()


func _start_outage() -> void:
	_outage_t = OUTAGE_TIME
	lights.outage = true
	Enemy.light_slow = lights
	var night := Game.current.night_overlay
	night.lights = arena.light_points
	night.light_radius = StreetLights.SAFE_RADIUS
	night.radius_override = 260.0
	night.set_night(true)
	Game.current.hud.announce(tr("EVT_OUTAGE"), Color("ffd23a"))
	print("[Vlys] Elektrik kesintisi")


func _end_outage() -> void:
	if not lights or not lights.outage:
		return
	lights.outage = false
	lights.queue_redraw()
	Enemy.light_slow = null
	var night := Game.current.night_overlay
	night.lights = []
	night.radius_override = 0.0
	night.set_night(RunState.get_danger().is_night(RunState.wave) and _running)


# ---------------- Sahne nesneleri ----------------

func _spawn_props(wave: int) -> void:
	MapProp.clear_all()
	var theme := arena.theme
	var n_barrels := theme.barrels if theme else 7
	var n_cars := theme.cars if theme else 5
	var pts := arena.free_points.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = RunState.run_seed + wave * 31
	# Fisher-Yates
	for i in range(pts.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Vector2 = pts[i]
		pts[i] = pts[j]
		pts[j] = tmp
	var player_pos := Game.get_player().global_position
	var highway := arena.style() == MapTheme.Style.HIGHWAY
	var colors := [Color("4a5a6e"), Color("6e2a2a"), Color("3e5a3a"), Color("7a6a3a"), Color("5a5a5a"), Color("2e3a5a")]
	for p: Vector2 in pts:
		if p.distance_to(player_pos) < 260.0:
			continue
		if n_cars > 0:
			n_cars -= 1
			var car := WreckCar.new()
			car.color = colors[rng.randi() % colors.size()]
			car.rotation = (rng.randf_range(-0.25, 0.25) if highway else rng.randf_range(-PI, PI))
			add_child(car)
			car.global_position = p
		elif n_barrels > 0:
			n_barrels -= 1
			var b := ExplosiveBarrel.new()
			add_child(b)
			b.global_position = p
			if rng.randf() < 0.5 and n_barrels > 0:   # yan yana ikinci varil (zincir)
				n_barrels -= 1
				var b2 := ExplosiveBarrel.new()
				add_child(b2)
				b2.global_position = p + Vector2(46, 10)
		else:
			break
