class_name Tutorial
extends Control
## İlk 60 saniye eğitimi: oyun içinde, adım adım ve oyunu durdurmadan.
## Adımlar: hareket → 5 zombi öldür → malzeme topla → ULTİ (hazır verilir: ilk "vay" anı) → kaçış manevrası.
## İlk dalga eğitim boyunca daha seyrek gelir. Bitince/atlanınca meta["tutorial_done"] = true.

enum Step { MOVE, KILL, COLLECT, ULTI, DASH, DONE }

const KILL_TARGET := 5
const COLLECT_TARGET := 8
const MOVE_TARGET := 420.0   ## px

var hud: Hud
var player: Player
var wave_manager: WaveManager

var _step: int = Step.MOVE
var _progress: float = 0.0
var _last_pos: Vector2
var _mat_last: int = 0     ## COLLECT: son görülen malzeme; yalnızca artışlar sayılır (mağazada harcama ilerlemeyi silmez)
var _t: float = 0.0
var _panel: PanelContainer
var _label: Label
var _count: Label
var _skip: Button
var _hand: Control


static func is_done() -> bool:
	return bool(SaveManager.meta.get("tutorial_done", false))


## Eğitim run'ı: Eski Asker + tabanca (otomatik ateş, yaklaşmak gerekmez), şehir, en düşük tehlike
static func start_run() -> void:
	RunState.start_new_run(&"veteran", RunState.get_config().min_danger())
	RunState.map_id = &"city"
	RunState.add_weapon("pistol", 1)
	RunState.tutorial = true
	SceneRouter.go_to(GameConst.SCENE_GAME)


static func mark_done() -> void:
	SaveManager.meta["tutorial_done"] = true
	SaveManager.save_meta()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build()
	_last_pos = player.global_position
	Events.enemy_killed.connect(_on_kill)
	Events.materials_changed.connect(_on_materials)
	print("[Vlys] Eğitim başladı")
	_enter(Step.MOVE)


func _build() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.09, 0.82)
	sb.border_color = Color("ffcf4a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)
	_label = UiKit.label("", 28, Color.WHITE)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(560, 0)
	row.add_child(_label)
	_count = UiKit.label("", 28, Color("ffcf4a"))
	row.add_child(_count)
	_skip = UiKit.button(tr("TUT_SKIP"), 20, Vector2(110, 46), Color("5a4a66"))
	_skip.pressed.connect(_finish.bind(true))
	add_child(_skip)
	_hand = Control.new()
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hand.draw.connect(_draw_hint)
	add_child(_hand)


func skip_button() -> Control:
	return _skip


func _process(delta: float) -> void:
	_t += delta
	var vp := get_viewport_rect().size
	_panel.position = Vector2((vp.x - _panel.size.x) * 0.5, 150)
	_skip.position = Vector2(_panel.position.x + _panel.size.x + 12, _panel.position.y + (_panel.size.y - _skip.size.y) * 0.5)
	if wave_manager and RunState.wave == 1 and _step != Step.DONE:
		wave_manager.event_spawn_mult = minf(wave_manager.event_spawn_mult, 0.55)   # ısınma: seyrek zombi
	match _step:
		Step.MOVE:
			_progress += player.global_position.distance_to(_last_pos)
			_last_pos = player.global_position
			if _progress >= MOVE_TARGET:
				_enter(Step.KILL)
		Step.ULTI:
			if player.actions.ult_active:
				_enter(Step.DASH)
		Step.DASH:   # bekleme süresi yeniden dolmaya başladıysa kaçış yapılmıştır
			var cd := player.actions.dash_cooldown_left()
			if cd > _progress + 0.01:
				_enter(Step.DONE)
			else:
				_progress = cd
	_hand.queue_redraw()


func _on_kill(_e: Node2D, _p: Vector2) -> void:
	if _step == Step.KILL:
		_progress += 1.0
		_count.text = "%d/%d" % [int(_progress), KILL_TARGET]
		if _progress >= KILL_TARGET:
			_enter(Step.COLLECT)


func _on_materials(amount: int) -> void:
	if _step == Step.COLLECT:
		_progress += maxi(amount - _mat_last, 0)
		_mat_last = amount
		_count.text = "%d/%d" % [mini(int(_progress), COLLECT_TARGET), COLLECT_TARGET]
		if _progress >= COLLECT_TARGET:
			_enter(Step.ULTI)


func _enter(step: int) -> void:
	_step = step
	_progress = 0.0
	_count.text = ""
	print("[Vlys] Eğitim adımı: %s" % Step.keys()[step])
	match step:
		Step.MOVE:
			_label.text = tr("TUT_MOVE")
		Step.KILL:
			_label.text = tr("TUT_KILL")
			_count.text = "0/%d" % KILL_TARGET
		Step.COLLECT:
			_mat_last = RunState.materials
			_label.text = tr("TUT_COLLECT")
			_count.text = "0/%d" % COLLECT_TARGET
		Step.ULTI:
			player.actions.add_rage(PlayerActions.RAGE_MAX)   # ilk "vay" anı garanti
			_label.text = tr("TUT_ULTI")
		Step.DASH:
			_label.text = tr("TUT_DASH")
			_progress = player.actions.dash_cooldown_left()
		Step.DONE:
			_finish(false)
	if step != Step.DONE:
		Sfx.play(&"pickup", 4.0, 1.5, 0.0)
		_panel.pivot_offset = _panel.size * 0.5
		_panel.scale = Vector2(1.12, 1.12)
		create_tween().tween_property(_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _finish(skipped: bool) -> void:
	_step = Step.DONE
	mark_done()
	print("[Vlys] Eğitim %s" % ("atlandı" if skipped else "tamamlandı"))
	if not skipped:
		hud.announce(tr("TUT_DONE"), Color("ffcf4a"))
		Sfx.play(&"level_up")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


## İpucu çizimleri: sürükleyen el (hareket) ve düğmeleri gösteren zıplayan ok (ulti/kaçış)
func _draw_hint() -> void:
	var vp := get_viewport_rect().size
	match _step:
		Step.MOVE:
			var k := fmod(_t, 1.6) / 1.6
			var start := Vector2(vp.x * 0.5 - 160, vp.y * 0.72)
			var p := start + Vector2(320 * smoothstep(0.1, 0.8, k), -40 * sin(k * PI))
			var alpha := clampf(minf(k * 6.0, (1.0 - k) * 6.0), 0.0, 1.0)
			_hand.draw_line(start, p, Color(1, 1, 1, 0.25 * alpha), 6.0, true)
			_hand.draw_circle(start, 46.0, Color(1, 1, 1, 0.08 * alpha))
			_hand.draw_arc(start, 46.0, 0, TAU, 32, Color(1, 1, 1, 0.35 * alpha), 3.0, true)
			_draw_finger(p, alpha)
		Step.ULTI:
			_draw_arrow_to(hud.ult_button)
		Step.DASH:
			_draw_arrow_to(hud.dash_button)


func _draw_finger(p: Vector2, alpha: float) -> void:
	var c := Color(1, 1, 1, alpha)
	var ol := Color(0.1, 0.08, 0.12, alpha)
	var palm := Rect2(p + Vector2(-16, 18), Vector2(40, 40))
	_hand.draw_rect(palm.grow(3), ol)
	_hand.draw_rect(palm, c)
	_hand.draw_rect(Rect2(p + Vector2(-7, -14), Vector2(16, 36)).grow(3), ol)
	_hand.draw_rect(Rect2(p + Vector2(-7, -14), Vector2(16, 36)), c)
	_hand.draw_circle(p + Vector2(1, -14), 11.0, ol)
	_hand.draw_circle(p + Vector2(1, -14), 8.0, c)
	_hand.draw_circle(p + Vector2(1, -18), 22.0 + 6.0 * sin(_t * 8.0), Color(1, 0.85, 0.3, 0.25 * alpha))


func _draw_arrow_to(target: Control) -> void:
	if target == null or not target.is_visible_in_tree():
		return
	var r := target.get_global_rect()
	var tip := r.get_center() + Vector2(0, -r.size.y * 0.5 - 10 - 12 * absf(sin(_t * 5.0)))
	var col := Color("ffcf4a")
	var pts := PackedVector2Array([tip, tip + Vector2(-26, -30), tip + Vector2(-10, -30), tip + Vector2(-10, -70),
		tip + Vector2(10, -70), tip + Vector2(10, -30), tip + Vector2(26, -30)])
	var outline := pts.duplicate()
	outline.append(pts[0])
	_hand.draw_colored_polygon(pts, col)
	_hand.draw_polyline(outline, Color(0.1, 0.08, 0.12), 4.0, true)
	_hand.draw_arc(r.get_center(), r.size.x * 0.5 + 8 + 4 * sin(_t * 6.0), 0, TAU, 40, Color(1, 0.85, 0.3, 0.7), 4.0, true)
