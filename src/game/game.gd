class_name Game
extends Node2D
## Oyun sahnesinin yöneticisi: run akışını (durum makinesini) yürütür.
##
##   WAVE ──(süre bitti)──> INTERMISSION: [Level-up + dalga ödülü seçimleri] ──> [Mağaza] ──> WAVE ...
##     │
##     └──(can 0)──> GAME_OVER          son dalga geçildi ──> VICTORY

enum State { WAVE, INTERMISSION, GAME_OVER, VICTORY }

## Sahnedeki aktif oyun (silahlar, düşmanlar, efektler kök düğümlere buradan ulaşır)
static var current: Game

var state: State = State.WAVE

@onready var arena: Arena = $World/Arena
@onready var player: Player = $World/Actors/Player
@onready var enemies_root: Node2D = $World/Actors/Enemies
@onready var pickups_root: Node2D = $World/Pickups
@onready var projectiles_root: Node2D = $World/Projectiles
@onready var effects_root: Node2D = $World/Effects
@onready var camera: GameCamera = $Camera
@onready var joystick: VirtualJoystick = $UI/Joystick
@onready var wave_manager: WaveManager = $WaveManager
@onready var hud: Hud = $UI/HUD
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var intermission: IntermissionPanel = $UI/IntermissionPanel
@onready var level_up_screen: LevelUpScreen = $UI/LevelUpScreen
@onready var shop: ShopScreen = $UI/ShopScreen
var boss_chest_screen: BossChestScreen

var _auto_test: bool = false   ## --auto: seçimleri ve mağazayı kendiliğinden geç (CI)
var _probe: BalanceProbe = null   ## --balance: denge ölçüm botu
var _auto_stats: bool = false  ## --auto-stats: yalnızca stat seçimlerini otomatik yap (mağaza görüntüsü için)
var night_overlay: NightOverlay
var achievements: AchievementTracker
var run_events: RunEvents


static func get_player() -> Player:
	return current.player if current else null


static func get_arena() -> Arena:
	return current.arena if current else null


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	# Sahne doğrudan (F6) çalıştırılırsa test için yeni run başlat.
	if not RunState.is_active and "--daily" in GameArgs.user():
		MetaProgress.start_daily_run()
		RunEvents.no_offers = true
		_apply_test_args()
	if not RunState.is_active and "--weekly" in GameArgs.user():   # CI/test: bu haftanın meydan okuması
		var wk := Weekly.setup()
		RunState.start_new_run(StringName(_test_character()), int(wk["danger"]))
		Weekly.begin_run(wk)
		RunEvents.no_offers = true
		_apply_test_args()
	if not RunState.is_active:
		RunEvents.no_offers = true   # sahne doğrudan açıldı (test): teklif penceresi akışı bekletmesin
		RunState.start_new_run(StringName(_test_character()), _test_danger())
		_apply_test_args()
	if RunState.weapons.is_empty() and _probe:   # denge botu: oyuncu gibi tek başlangıç silahı
		var opts := RunState.get_character().starting_weapon_options
		RunState.weapons.append({"family": opts[RunState.rng.randi() % opts.size()], "tier": 1})
	if RunState.weapons.is_empty():
		var allowed := WeaponDB.families_for(RunState.get_character())
		for w in GameConst.TEST_START_WEAPONS:
			if w[0] in allowed and RunState.has_weapon_slot():
				RunState.weapons.append({"family": w[0], "tier": w[1]})
		if RunState.weapons.is_empty():
			RunState.weapons.append({"family": RunState.get_character().starting_weapon_options[0], "tier": 1})
	if RunState.wave == 1 and not RunState.resumed and not RunState.boosts_applied:   # Market takviyeleri
		RunState.boosts_applied = true
		if MetaProgress.use_boost("supply_crate"):
			RunState.materials += MetaProgress.SUPPLY_CRATE_MATERIALS
		if not RunState.weapons.is_empty() and int(RunState.weapons[0]["tier"]) < 2 and MetaProgress.use_boost("weapon_kit"):
			RunState.weapons[0]["tier"] = 2
	if "--test-t4" in GameArgs.user():   # CI: Tier IV güçleri + sinerjiler + efsanevi eşyalar
		RunState.weapons = [{"family": "pistol", "tier": 4}, {"family": "molotov", "tier": 4}, {"family": "smg", "tier": 4},
			{"family": "flamethrower", "tier": 4}, {"family": "machete", "tier": 4}, {"family": "revolver", "tier": 4}]
		for id in ["gunpowder", "magnet_glove", "adrenaline", "shelter_map", "vaccine", "bloody_bag"]:
			RunState.add_item(id)
	if "--evo-test" in GameArgs.user():   # CI: Tier IV + tarif eşyaları -> ilk dalga sonunda evrim
		RunState.weapons = [{"family": "pistol", "tier": 4}, {"family": "machete", "tier": 4}, {"family": "shotgun", "tier": 4},
			{"family": "smg", "tier": 4, "evo": true}]
		for id in ["scope", "whetstone", "gunpowder"]:
			RunState.add_item(id)
	for a in GameArgs.user():   # test: --weapons=cleaver:4,dynamite:2 (karakter kısıtı yok)
		if a.begins_with("--weapons="):
			RunState.weapons = []
			for part in a.get_slice("=", 1).split(","):
				RunState.weapons.append({"family": part.get_slice(":", 0), "tier": int(part.get_slice(":", 1)) if ":" in part else 1})
	arena.apply_theme(MapDB.get_map(RunState.map_id))
	print("[Vlys] Harita: %s" % RunState.map_id)
	player.apply_character()
	player.refresh_stats()
	player.rebuild_weapons()

	player.global_position = arena.get_center()
	player.reset_physics_interpolation()
	player.joystick = joystick
	joystick.blocked_controls.append(hud.pause_button)
	joystick.blocked_controls.append_array(hud.action_controls())
	joystick.double_tapped.connect(player.actions.try_dash)
	hud.dash_pressed.connect(player.actions.try_dash)
	hud.ultimate_pressed.connect(player.actions.try_ultimate)
	camera.setup(player, arena.get_rect())
	wave_manager.enemies_root = enemies_root
	wave_manager.markers_root = pickups_root   # X işaretleri zeminde, karakterlerin altında

	night_overlay = NightOverlay.new()
	night_overlay.vision_radius = float(RunState.danger_rules().get("vision_radius", 420.0))
	add_child(night_overlay)
	print("[Vlys] Tehlike kademesi: %d" % RunState.danger)

	if RunState.tutorial or "--tutorial" in GameArgs.user():
		var tut := Tutorial.new()
		tut.hud = hud
		tut.player = player
		tut.wave_manager = wave_manager
		$UI.add_child(tut)
		joystick.blocked_controls.append(tut.skip_button())

	achievements = AchievementTracker.new()
	add_child(achievements)
	add_child(QuestTracker.new())   # günlük görevler
	run_events = RunEvents.new()
	$World.add_child(run_events)
	add_child(GameAudio.new())   # efektler, müzik geçişleri, hitstop
	$World.move_child(run_events, $World/Actors.get_index())
	run_events.setup(arena)

	if "--new-enemies" in GameArgs.user():
		get_tree().create_timer(4.0).timeout.connect(_test_riot_block)
	wave_manager.wave_finished.connect(_on_wave_finished)
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.player_died.connect(_on_player_died)
	hud.pause_pressed.connect(_open_pause)
	intermission.continue_pressed.connect(_on_intermission_continue)
	intermission.secondary_pressed.connect(_on_intermission_secondary)

	boss_chest_screen = BossChestScreen.new()
	$UI.add_child(boss_chest_screen)
	$UI.move_child(boss_chest_screen, shop.get_index() + 1)

	_emit_initial_hud_state()
	if RunState.resumed:
		# Kayıttan devam: kayıt dalga arasında alınır -> bekleyen seçimler + mağaza
		RunState.resumed = false
		state = State.INTERMISSION
		player.set_controls_enabled(false)
		_run_intermission()
	else:
		_start_wave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		_open_pause()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:   # Android geri tuşu
			if not get_tree().paused:
				_open_pause()
		NOTIFICATION_APPLICATION_PAUSED:
			# Uygulama arka plana atıldı: oyunu dondur. (Kayıt dalga sonlarında yapılır.)
			if state == State.WAVE and is_inside_tree() and not get_tree().paused and not Ads.showing():
				_open_pause()


# ---------------- Akış ----------------

func _start_wave() -> void:
	var curse := false
	if run_events.wants_curse_offer(RunState.wave):
		curse = await run_events.ask_curse($UI, _auto_test)
		if state != State.INTERMISSION and state != State.WAVE:
			return
	state = State.WAVE
	player.reset_for_wave(RunState.current_hp)
	player.set_controls_enabled(true)
	player.on_wave_start()
	var night := RunState.get_danger().is_night(RunState.wave)
	night_overlay.set_night(night)
	hud.set_night(night)
	if night:
		print("[Vlys] Gece dalgası | dalga: %d" % RunState.wave)
	if RunState.endless and RunState.wave == RunState.get_config().total_waves + 1:
		hud.survive_banner()   # 20 dalga bitti: artık hayatta kalma ve sıralama
	elif RunState.endless and RunState.wave % 10 == 0:
		hud.survive_banner(RunState.wave)
	run_events.on_wave_start(RunState.wave, curse)
	Synergy.on_wave_start(player)
	wave_manager.start_wave(RunState.wave)


## Tehlike mekanikleri: ölüm patlaması, yeniden kalkma...
func _on_enemy_killed(enemy: Enemy, pos: Vector2) -> void:
	if state != State.WAVE:
		return
	for m in RunState.get_danger().modifiers:
		m.enemy_died(enemy, pos)
	EndlessCurse.enemy_died(enemy, pos)


func _on_wave_finished(finished_wave: int) -> void:
	if state != State.WAVE:
		return
	var leftover := MaterialPickup.total_value()
	print("[Vlys] Dalga %d bitti | öldürülen: %d | can: %d/%d | silah: %d | malzeme: %d (+%d yerde) | seviye: %d" % [
		finished_wave, RunState.kills, player.hp, player.max_hp, RunState.weapons.size(),
		RunState.materials, leftover, RunState.level])
	RunState.bank_leftovers(leftover)
	achievements.on_wave_finished(finished_wave, player)
	Evolution.check_run()   # Tier IV + tarif eşyası -> evrimleşmiş silah
	if "--end-after-wave" in GameArgs.user():   # CI: run sonu (elmas, kod defteri, günlük skor)
		_clear_battlefield()
		_end_run(false)
		return
	_clear_battlefield()
	if RunState.is_final_wave():
		_on_victory()
		return
	state = State.INTERMISSION
	player.set_controls_enabled(false)
	RunState.complete_wave()   # +1 dalga ödülü (ücretsiz stat seçimi)
	_announce_unlocks(RunState.bank_progress())
	RunState.save_to_disk()   # uygulama kapanırsa buradan devam edilir
	_run_intermission()


## Dalga arası: önce bekleyen level-up + dalga ödülü seçimleri, sonra mağaza.
func _run_intermission() -> void:
	if RunState.pending_level_ups > 0 or RunState.pending_wave_rewards > 0:
		if _probe and _probe.smart:
			_probe.pick_level_ups(load(LevelUpScreen.TABLE_PATH) as UpgradeTable)
		elif _auto_test or _auto_stats:
			_auto_pick_level_ups()
		else:
			level_up_screen.open()
			await level_up_screen.finished
		RunState.save_to_disk()
	# Boss Sandığı: garantili epik/efsanevi ücretsiz seçim (marketten önce)
	while RunState.boss_chests > 0:
		if _auto_test:
			BossChestScreen.auto_pick()
		else:
			boss_chest_screen.open()
			await boss_chest_screen.finished
		if state != State.INTERMISSION:
			return
	if _auto_test:
		if _probe and _probe.smart:
			RunState.shop_offers = _probe.smart_shop(ShopLogic.refill(RunState.shop_offers))
		else:
			RunState.shop_offers = ShopLogic.auto_shop(ShopLogic.refill(RunState.shop_offers))
		RunState.shop_wave = RunState.wave
		_start_wave()
		return
	await Ads.interstitial("shop")   # zorunlu geçiş reklamı (en az 3,5 dk arayla)
	if state != State.INTERMISSION:
		return
	shop.open()
	await shop.closed
	if state == State.INTERMISSION:
		_start_wave()


func _auto_pick_level_ups() -> void:
	var table := load(LevelUpScreen.TABLE_PATH) as UpgradeTable
	var picks := RunState.pending_level_ups + RunState.pending_wave_rewards
	while RunState.pending_level_ups + RunState.pending_wave_rewards > 0:
		var opt: Dictionary = table.roll_options(1, RunState.wave, player.stats.luck, RunState.rng)[0]
		RunState.apply_upgrade(opt["stat"], opt["amount"])
		if RunState.pending_level_ups > 0:
			RunState.pending_level_ups -= 1
		else:
			RunState.pending_wave_rewards -= 1
	print("[Vlys] Test: level-up'lar otomatik seçildi (%d) | statlar: %s" % [picks, str(RunState.stat_bonuses)])


func _on_intermission_continue() -> void:
	match state:
		State.GAME_OVER, State.VICTORY:
			if RunState.is_active:
				RunState.end_run(state == State.VICTORY)
			SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


## 20. dalga bitti: galibiyet kaydedilir ve soru sorulmadan Sonsuz Mod'a geçilir (Megabonk tarzı:
## run oyuncu ölene kadar sürer, sıralamaya ulaşılan dalga/skor girer). 21. dalga "HAYATTA KAL!" yazısıyla başlar.
func _on_victory() -> void:
	state = State.VICTORY
	wave_manager.stop()
	player.set_controls_enabled(false)
	RunState.record_win()
	achievements.on_victory()
	Sfx.play(&"victory")
	print("[Vlys] Zafer! %d dalga tamamlandı" % RunState.wave)
	_start_endless()


## Dalga sonunda açılan karakter(ler): büyük duyuru
func _announce_unlocks(ids: Array) -> void:
	for id: String in ids:
		var c := CharacterDB.get_character(id)
		hud.announce(tr("CHAR_UNLOCKED").format({"name": tr(c.name_key)}), Color("ffd84a"))
		Sfx.play(&"level_up")


func _start_endless() -> void:
	if state != State.VICTORY:
		return
	RunState.start_endless()
	print("[Vlys] Sonsuz mod başladı")
	state = State.INTERMISSION
	RunState.complete_wave()
	_announce_unlocks(RunState.bank_progress())
	RunState.save_to_disk()
	_run_intermission()


func _on_player_died() -> void:
	if state != State.WAVE:
		return
	print("[Vlys] Oyuncu öldü | dalga: %d | öldürülen: %d" % [RunState.wave, RunState.kills])
	# Reklam izle, %50 canla devam et (run başına 1 kez, her modda)
	if not RunState.ad_revive_used and Ads.rewarded_ready("revive"):
		if await Ads.offer("revive", tr("AD_REVIVE_TITLE"), tr("AD_REVIVE_BODY"), tr("AD_REVIVE_YES")):
			RunState.ad_revive_used = true
			if state == State.WAVE:
				player.revive(0.5)
				return
	# Market: Canlanma Kiti (run başına 1)
	if state == State.WAVE and not RunState.kit_revive_used and MetaProgress.use_boost("revive_kit"):
		RunState.kit_revive_used = true
		Achievements.toast(tr("BOOST_REVIVE_KIT"), tr("BOOST_REVIVE_USED"))
		player.revive(0.5)
		return
	if state == State.WAVE:
		_end_run(false)


func _end_run(victory: bool) -> void:
	state = State.VICTORY if victory else State.GAME_OVER
	wave_manager.stop()
	player.set_controls_enabled(false)
	RunState.end_run(victory)
	Events.run_ended.emit(victory)
	var msg := tr("RUN_VICTORY") if victory else tr("RUN_DEFEAT")
	if RunState.win_recorded:
		msg = tr("RUN_SURVIVED").format({"n": RunState.wave})
	var lr := RunState.last_rank
	if not lr.is_empty() and lr.get("weekly", false):
		msg += "\n" + tr("WEEKLY_RUN_SCORE").format({"score": UiKit.thousands(int(lr["score"]))})
		if lr.get("best", false):
			msg += "\n" + tr("WEEKLY_NEW_RECORD")
	elif not lr.is_empty():
		msg += "\n" + tr("RUN_SCORE").format({"score": UiKit.thousands(int(lr["score"])), "rank": int(lr["rank"]), "total": int(lr["total"])})
		if lr.get("best", false):
			msg += "\n" + tr("RUN_NEW_RECORD")
	if RunState.last_gem_reward > 0:
		msg += "\n" + tr("RUN_GEMS").format({"n": RunState.last_gem_reward})
	if RunState.last_pass_xp > 0:
		msg += "\n" + tr("RUN_PASS_XP").format({"n": RunState.last_pass_xp, "t": SeasonPass.tier(), "m": SeasonPass.TIERS})
	await Ads.interstitial("run_end")   # zorunlu geçiş reklamı (sıklık sınırlı)
	intermission.show_message(msg, tr("BTN_OK"), tr("RANK_TITLE"))
	var gems := RunState.last_gem_reward
	if gems > 0 and Ads.rewarded_ready("gems"):   # ödüllü: elmasları 2 katına çıkar
		intermission.set_extra(tr("AD_GEMS_X2").format({"n": gems}), func() -> void:
			if await Ads.rewarded("gems"):
				SaveManager.add_gems(gems)
				intermission.title_label.text += "\n" + tr("AD_GEMS_GOT").format({"n": gems})
				intermission.set_extra("", Callable())
				Sfx.play(&"buy"))


## Oyun sonu panelinin ikinci butonu: sıralama ekranı
func _on_intermission_secondary() -> void:
	if state == State.GAME_OVER or state == State.VICTORY:
		if RunState.is_active:
			RunState.end_run(state == State.VICTORY)
		SceneRouter.go_to(GameConst.SCENE_LEADERBOARD)


## Test / CI için: godot res://src/game/game.tscn -- --test-wave=7
func _apply_test_args() -> void:
	print("[Vlys] Test: karakter %s" % RunState.character_id)
	for arg in GameArgs.user():
		if arg.begins_with("--test-wave="):
			RunState.wave = maxi(1, arg.get_slice("=", 1).to_int())
			print("[Vlys] Test: %d. dalgadan başlanıyor" % RunState.wave)
			if RunState.wave > RunState.get_config().total_waves:
				RunState.start_endless()   # 20'den sonraki test dalgaları Sonsuz Mod'dadır
		elif arg == "--auto":
			_auto_test = true
			player.auto_move = true
		elif arg.begins_with("--balance"):
			_auto_test = true   # seçimler + mağaza otomatik, ölümsüzlük yok
			var mode := arg.get_slice("=", 1) if "=" in arg else "still"
			player.auto_move = mode == "kite"
			_probe = BalanceProbe.new()
			add_child(_probe)
			_probe.setup(player, mode)
		elif arg == "--auto-stats":
			_auto_stats = true
		elif arg == "--ui-auto":   # test: dalga arası ekranları gerçek arayüzle geçilir (bkz. UiClicker)
			player.auto_move = true
			var clicker := UiClicker.new()
			clicker.game = self
			add_child(clicker)
		elif arg == "--boss-now":
			WaveManager.test_boss_now = true
		elif arg == "--weak-bosses":
			WaveManager.test_boss_hp_scale = 0.015
			WaveManager.test_boss_only = true
			print("[Vlys] Test: zayıf boss'lar")
		elif arg.begins_with("--map="):
			RunState.map_id = arg.get_slice("=", 1)
		elif arg == "--new-enemies":
			WaveManager.test_pool = [&"screamer", &"riot", &"digger", &"leech", &"ghost", &"dog"]
		elif arg == "--synergy-test":
			Synergy.test_force = true
		elif arg == "--events-test":
			RunEvents.test_all = true
		elif arg == "--full-rage":
			player.actions.add_rage(PlayerActions.RAGE_MAX)
		elif arg == "--full-slots":   # CI: silah yerleri dolu + ilk silah seçili (sandıkta "yerine al")
			var fams := WeaponDB.families_for(RunState.get_character())
			while RunState.weapons.size() < RunState.max_weapon_slots() and not fams.is_empty():
				RunState.add_weapon(fams[RunState.weapons.size() % fams.size()], 1 + RunState.weapons.size() % 3)
			(func() -> void:
				boss_chest_screen._slots.selected = 0
				boss_chest_screen._build_cards()).call_deferred()
		elif arg == "--die-now":   # test: 1 sn sonra öl (reklamla canlanma teklifi)
			get_tree().create_timer(1.0).timeout.connect(func() -> void: player.take_damage(99999.0))
		elif arg == "--pause-screen":   # CI ekran görüntüsü: duraklatma + silah özellikleri
			(func() -> void:
				pause_menu.open()
				pause_menu._slots.selected = 0
				pause_menu._slots.refresh()).call_deferred()
		elif arg == "--chest-screen":   # CI ekran görüntüsü: Boss Sandığı seçim ekranı
			RunState.boss_chests = 1
			RunState.wave = maxi(RunState.wave, 12)
			(func() -> void: boss_chest_screen.open()).call_deferred()
		elif arg == "--god":
			player.god_mode = true
			print("[Vlys] Test: ölümsüzlük açık")


## --danger=<1-5>
func _test_danger() -> int:
	for arg in GameArgs.user():
		if arg.begins_with("--danger="):
			return arg.get_slice("=", 1).to_int()
	return RunState.get_config().min_danger()


## --character=<id> (yoksa kaşif)
func _test_character() -> String:
	for arg in GameArgs.user():
		if arg.begins_with("--character="):
			return arg.get_slice("=", 1)
	return CharacterDB.DEFAULT_ID


func _clear_battlefield() -> void:
	player.on_wave_end()
	run_events.on_wave_end()
	Synergy.on_wave_end()
	Hazard.clear_all(get_tree())
	night_overlay.set_night(false)
	hud.set_night(false)
	wave_manager.clear_pending()
	MaterialPickup.clear_all()
	for e in Enemy.active.duplicate():
		e.remove_silently()
	for p in projectiles_root.get_children():
		if p is CanvasItem and (p as CanvasItem).visible:
			Pools.despawn(p)


## Telefon dik çevrilince vb. dışarıdan duraklatma
func pause_from_outside() -> void:
	_open_pause()


func _open_pause() -> void:
	if state == State.WAVE:
		pause_menu.open()


func _emit_initial_hud_state() -> void:
	Events.materials_changed.emit(RunState.materials)
	Events.bank_changed.emit(RunState.banked_materials)
	Events.xp_changed.emit(RunState.xp, RunState.xp_required(), RunState.level)


## Test (--new-enemies): kalkanlı polisin önden gelen vuruşu engellemesi rastgeleliğe kalmasın
func _test_riot_block() -> void:
	var data := wave_manager.find_enemy(&"riot")
	if data == null or player == null:
		return
	var e := wave_manager.spawn_enemy_now(data, player.global_position + Vector2(260, 0))
	if e == null:
		return
	var info := HitInfo.new()
	info.amount = 1
	info.direction = (e.global_position - player.global_position).normalized()   # oyuncudan, önden
	e.take_hit(info)

