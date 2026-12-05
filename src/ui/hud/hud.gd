class_name Hud
extends Control
## Oyun içi HUD: can, XP/seviye, malzeme, dalga, geri sayım, duraklatma.
## Yalnızca Events sinyallerini dinler; oyun mantığına doğrudan bağlı değildir.

signal pause_pressed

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


func _ready() -> void:
	Events.player_health_changed.connect(_on_health_changed)
	Events.xp_changed.connect(_on_xp_changed)
	Events.materials_changed.connect(_on_materials_changed)
	Events.bank_changed.connect(_on_bank_changed)
	_on_bank_changed(RunState.banked_materials)
	Events.wave_started.connect(_on_wave_started)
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
	_refresh_texts()
	_on_timer_changed(duration)


func _on_timer_changed(time_left: float) -> void:
	var secs := ceili(time_left)
	timer_label.text = str(secs)
	timer_label.modulate = Color("ff4f5e") if secs <= 5 else Color.WHITE


func _refresh_texts() -> void:
	wave_label.text = tr("HUD_WAVE_ENDLESS" if RunState.endless else "HUD_WAVE").format({"n": _wave, "m": RunState.get_config().total_waves})
	level_label.text = tr("HUD_LEVEL").format({"n": RunState.level})
	_refresh_danger()
