class_name Game
extends Node2D
## Oyun sahnesinin yöneticisi: run akışını (durum makinesini) yürütür.
##
##   WAVE ──(süre bitti)──> INTERMISSION ──> [LEVEL_UP] ──> [SHOP] ──> WAVE ...
##     │                                                (Aşama 5)   (Aşama 6)
##     └──(can 0)──> GAME_OVER          son dalga geçildi ──> VICTORY

enum State { WAVE, INTERMISSION, GAME_OVER, VICTORY }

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


func _ready() -> void:
	# Sahne doğrudan (F6) çalıştırılırsa test için yeni run başlat.
	if not RunState.is_active:
		RunState.start_new_run(&"soldier", 0)

	player.global_position = arena.get_center()
	player.reset_physics_interpolation()
	player.joystick = joystick
	camera.setup(player, arena.get_rect())

	wave_manager.wave_finished.connect(_on_wave_finished)
	Events.player_died.connect(_on_player_died)
	hud.pause_pressed.connect(_open_pause)
	intermission.continue_pressed.connect(_on_intermission_continue)

	_emit_initial_hud_state()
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
			if state == State.WAVE and is_inside_tree() and not get_tree().paused:
				_open_pause()


# ---------------- Akış ----------------

func _start_wave() -> void:
	state = State.WAVE
	player.reset_for_wave(RunState.current_hp)
	player.set_controls_enabled(true)
	wave_manager.start_wave(RunState.wave)


func _on_wave_finished(finished_wave: int) -> void:
	if state != State.WAVE:
		return
	# TODO Aşama 4-5: kalan düşmanları temizle, yerdeki malzemeyi RunState.banked_materials'a aktar.
	if RunState.is_final_wave():
		_end_run(true)
		return
	state = State.INTERMISSION
	player.set_controls_enabled(false)
	RunState.complete_wave()
	RunState.save_to_disk()   # uygulama kapanırsa buradan devam edilir
	intermission.show_message(
		tr("WAVE_COMPLETE").format({"n": finished_wave}), tr("WAVE_NEXT"))


func _on_intermission_continue() -> void:
	match state:
		State.INTERMISSION:
			# TODO Aşama 5: bekleyen level-up varsa seçim ekranı
			# TODO Aşama 6: mağaza
			_start_wave()
		State.GAME_OVER, State.VICTORY:
			SceneRouter.go_to(GameConst.SCENE_MAIN_MENU)


func _on_player_died() -> void:
	if state != State.WAVE:
		return
	# TODO Aşama 9: "reklam izle, %50 canla devam et" teklifi
	_end_run(false)


func _end_run(victory: bool) -> void:
	state = State.VICTORY if victory else State.GAME_OVER
	wave_manager.stop()
	player.set_controls_enabled(false)
	RunState.end_run()
	Events.run_ended.emit(victory)
	intermission.show_message(tr("RUN_VICTORY") if victory else tr("RUN_DEFEAT"), tr("BTN_OK"))


func _open_pause() -> void:
	if state == State.WAVE:
		pause_menu.open()


func _emit_initial_hud_state() -> void:
	Events.materials_changed.emit(RunState.materials)
	Events.xp_changed.emit(RunState.xp, RunState.xp_required(), RunState.level)
