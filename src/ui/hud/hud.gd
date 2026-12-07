class_name Hud
extends Control
## Oyun içi HUD: can, XP/seviye, malzeme, dalga, geri sayım, duraklatma.
## Yalnızca Events sinyallerini dinler; oyun mantığına doğrudan bağlı değildir.

signal pause_pressed
signal dash_pressed
signal ultimate_pressed

@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_label: Label = %HpLabel
@onready var xp_bar: ProgressBar = %XpBar
@onready var level_label: Label = %LevelLabel
@onready var materials_label: Label = %MaterialsLabel
@onready var bank_label: Label = %BankLabel
@onready var wave_label: Label = %WaveLabel
@onready var timer_label: Label = %TimerLabel
@onready var pause_button: Button = %PauseButton

var _wave: int = 1
var _danger_label: Label   ## "Tehlike 3" rozeti (+ gece dalgasında ay simgesi)
var _night: bool = false
var _boss_box: VBoxContainer   ## üst ortada büyük boss can barları
var _boss_wave: bool = false
var _boss_bars: Array = []     ## [{enemy, bar, label}]
var _banner: Label             ## "EZİCİ GELİYOR!" duyurusu
var ult_button: ActionButton
var dash_button: ActionButton
var _action_box: Control
var _combo_label: Label
var _combo_k: float = 0.0
var _syn_label: Label
var _syn_t: float = 0.0


func _ready() -> void:
	Events.player_health_changed.connect(_on_health_changed)
	Events.xp_changed.connect(_on_xp_changed)
	Events.materials_changed.connect(_on_materials_changed)
	Events.bank_changed.connect(_on_bank_changed)
	_on_bank_changed(RunState.banked_materials)
	Events.wave_started.connect(_on_wave_started)
	Events.boss_phase_started.connect(_on_boss_phase_started)
	Events.wave_timer_changed.connect(_on_timer_changed)
	Events.settings_changed.connect(_refresh_texts)
	pause_button.pressed.connect(pause_pressed.emit)
	_danger_label = Label.new()
	_danger_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_danger_label.add_theme_font_size_override("font_size", 22)
	_danger_label.add_theme_color_override("font_outline_color", Color("1a1418"))
	_danger_label.add_theme_constant_override("outline_size", 6)
	_danger_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_label.add_sibling(_danger_label)
	_refresh_danger()
	_build_boss_ui()
	Events.boss_spawned.connect(_on_boss_spawned)
	_build_actions()


# ---------------- Ulti / Kaçış / Kombo ----------------

func _build_actions() -> void:
	_action_box = Control.new()
	_action_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_action_box)
	ult_button = ActionButton.new(tr("HUD_ULT"), Color("ff6a3a"), 132.0)
	ult_button.ready_glow = true
	ult_button.position = Vector2(-168, -170)
	ult_button.set_fill(0.0)
	ult_button.pressed.connect(ultimate_pressed.emit)
	_action_box.add_child(ult_button)
	dash_button = ActionButton.new(tr("HUD_DASH"), Color("6ad0ff"), 96.0)
	dash_button.position = Vector2(-290, -118)
	dash_button.pressed.connect(dash_pressed.emit)
	_action_box.add_child(dash_button)
	_combo_label = Label.new()
	_combo_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_combo_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_combo_label.offset_right = -24
	_combo_label.offset_top = -120
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", 40)
	_combo_label.add_theme_color_override("font_outline_color", Color("1a1418"))
	_combo_label.add_theme_constant_override("outline_size", 9)
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_label.pivot_offset = Vector2(160, 30)
	_combo_label.visible = false
	add_child(_combo_label)
	Events.rage_changed.connect(func(v: float, m: float) -> void: ult_button.set_fill(v / m))
	Events.dash_changed.connect(dash_button.set_fill)
	Events.combo_changed.connect(_on_combo)
	_syn_label = Label.new()
	_syn_label.position = Vector2(18, 168)
	_syn_label.add_theme_font_size_override("font_size", 18)
	_syn_label.add_theme_color_override("font_outline_color", Color("1a1418"))
	_syn_label.add_theme_constant_override("outline_size", 6)
	_syn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_syn_label)
	_refresh_synergies()


## Sol üstte sinerji setleri: "Kundakçı 2/3" (tamamlananlar altın renkte, ★)
func _refresh_synergies() -> void:
	if not RunState.is_active:
		return
	var lines: PackedStringArray = []
	var any_active := false
	for id in Synergy.IDS:
		var n := Synergy.count(id)
		if n <= 0:
			continue
		var done := n >= Synergy.NEED
		any_active = any_active or done
		lines.append("%s%s %d/%d" % ["★ " if done else "", tr(Synergy.name_key(id)), n, Synergy.NEED])
	_syn_label.text = "\n".join(lines)
	_syn_label.add_theme_color_override("font_color", Color("ffd84a") if any_active else Color("d8d0e0"))


## Olay duyurusu (ortada büyük yazı) + isteğe bağlı hedef oku
func announce(text: String, color: Color, target: Node2D = null) -> void:
	var l := UiKit.label(text, 44, color)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = 170
	l.offset_left = -500
	l.offset_right = 500
	l.add_theme_color_override("font_outline_color", Color("1a1418"))
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	if target:
		var a := EventArrow.new()
		a.target = target
		a.color = color
		add_child(a)
		target.tree_exiting.connect(a.queue_free)


## Sonsuz Mod başlangıcı (ve her 10 dalgada): ekranın ortasında büyük "HAYATTA KAL!" yazısı
func survive_banner(milestone: int = 0) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var big := UiKit.label(tr("SURVIVE_TITLE"), 96, Color("ff4f5e"))
	big.add_theme_color_override("font_outline_color", Color("1a0a0c"))
	big.add_theme_constant_override("outline_size", 16)
	box.add_child(big)
	var sub_text := tr("SURVIVE_SUB") if milestone <= 0 else tr("SURVIVE_MILESTONE").format({"n": milestone})
	var sub := UiKit.label(sub_text, 34, Color("ffd84a"))
	sub.add_theme_color_override("font_outline_color", Color("1a0a0c"))
	sub.add_theme_constant_override("outline_size", 10)
	box.add_child(sub)
	for c in box.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(1.6, 1.6)
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(box, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(box, "modulate:a", 0.0, 0.7)
	tw.tween_callback(box.queue_free)
	Events.screen_shake_requested.emit(0.4, 0.3)
	print("[Vlys] Hayatta kal! | dalga: %d" % RunState.wave)


func action_controls() -> Array[Control]:
	return [ult_button, dash_button]


func _on_combo(n: int) -> void:
	if n < 5:
		_combo_label.visible = false
		return
	_combo_label.visible = true
	_combo_label.text = tr("HUD_COMBO").format({"n": n})
	var col := Color("ffd23a")
	if n >= 100:
		col = Color("ff4a6a")
	elif n >= 50:
		col = Color("ff8a3a")
	_combo_label.add_theme_color_override("font_color", col)
	_combo_k = 1.0


func _tick_combo(delta: float) -> void:
	if _combo_k > 0.0:
		_combo_k = maxf(_combo_k - delta * 6.0, 0.0)
		_combo_label.scale = Vector2.ONE * (1.0 + _combo_k * 0.25)


# ---------------- Boss ----------------

func _build_boss_ui() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_box.grow_vertical = Control.GROW_DIRECTION_END
	_boss_box.offset_top = 168
	_boss_box.custom_minimum_size = Vector2(760, 0)
	_boss_box.offset_left = -380
	_boss_box.offset_right = 380
	_boss_box.add_theme_constant_override("separation", 4)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_box)
	_banner = UiKit.label("", 54, Color("ff4f5e"))
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = -140
	_banner.offset_bottom = -60
	_banner.offset_left = -500
	_banner.offset_right = 500
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	add_child(_banner)


func _on_boss_spawned(enemy: Node2D) -> void:
	var e := enemy as Enemy
	if e == null:
		return
	var name_text := e.brain.display_name() if e.brain else tr(e.data.name_key)
	var label := UiKit.label(name_text.to_upper(), 26, Color("ffd84a"))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(760, 30 if _boss_bars.is_empty() else 22)
	bar.max_value = e.max_hp
	bar.value = e.hp
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("2b1d2e")
	bg.set_corner_radius_all(6)
	bg.set_border_width_all(3)
	bg.border_color = Color("1a1418")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("c8323c")
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(label)
	_boss_box.add_child(bar)
	_boss_bars.append({"enemy": e, "bar": bar, "label": label, "id": e.get_instance_id()})
	_banner.text = tr("BOSS_INCOMING").format({"name": tr(e.brain.name_key if e.brain and e.brain.name_key != "" else e.data.name_key).to_upper()})
	_banner.visible = true
	_banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_banner.hide)


func _process(delta: float) -> void:
	_tick_combo(delta)
	_syn_t -= delta
	if _syn_t <= 0.0:
		_syn_t = 1.0
		_refresh_synergies()
	for i in range(_boss_bars.size() - 1, -1, -1):
		var b: Dictionary = _boss_bars[i]
		var e: Enemy = b["enemy"]
		if not is_instance_valid(e) or not e.is_alive or not e.is_boss():
			(b["bar"] as Node).queue_free()
			(b["label"] as Node).queue_free()
			_boss_bars.remove_at(i)
			continue
		var bar: ProgressBar = b["bar"]
		bar.max_value = e.max_hp
		bar.value = e.hp


func set_night(on: bool) -> void:
	_night = on
	_refresh_danger()


func _refresh_danger() -> void:
	if _danger_label == null:
		return
	var d := RunState.get_danger()
	_danger_label.visible = d.level > 0 or _night
	var text := tr("HUD_DANGER").format({"n": d.level}) if d.level > 0 else ""
	if _night:
		text += ("  " if text != "" else "") + tr("HUD_NIGHT")
	_danger_label.text = text
	_danger_label.add_theme_color_override("font_color", d.color if not _night else Color("9fb4ff"))


func _on_health_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current
	hp_label.text = "%d / %d" % [ceili(current), ceili(maximum)]


func _on_xp_changed(current: float, required: float, level: int) -> void:
	xp_bar.max_value = required
	xp_bar.value = current
	level_label.text = tr("HUD_LEVEL").format({"n": level})


func _on_materials_changed(amount: int) -> void:
	materials_label.text = str(amount)


## Önceki dalgadan kalan malzeme: toplananlar bu miktar bitene kadar ikiye katlanır
func _on_bank_changed(amount: int) -> void:
	bank_label.visible = amount > 0
	bank_label.text = "(+%d)" % amount


func _on_wave_started(wave: int, duration: float) -> void:
	_wave = wave
	_boss_wave = false   # boss dalgası önce normal süreyle başlar; süre bitince boss_phase_started gelir
	_refresh_texts()
	timer_label.add_theme_font_size_override("font_size", 60)
	_on_timer_changed(duration)


## Boss dalgasında süre bitti: boss geldi, geri sayım durur, dalga boss ölünce biter
func _on_boss_phase_started(_wave_no: int) -> void:
	_boss_wave = true
	timer_label.text = tr("HUD_KILL_BOSS")
	timer_label.add_theme_font_size_override("font_size", 44)
	timer_label.modulate = Color("ff4f5e")


func _on_timer_changed(time_left: float) -> void:
	if _boss_wave:
		return
	var secs := ceili(time_left)
	timer_label.text = str(secs)
	timer_label.modulate = Color("ff4f5e") if secs <= 5 else Color.WHITE


func _refresh_texts() -> void:
	wave_label.text = tr("HUD_WAVE_ENDLESS" if RunState.endless else "HUD_WAVE").format({"n": _wave, "m": RunState.get_config().total_waves})
	level_label.text = tr("HUD_LEVEL").format({"n": RunState.level})
	_refresh_danger()
