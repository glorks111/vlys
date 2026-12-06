class_name LevelUpScreen
extends Control
## Dalga sonunda her seviye atlama için 4 stat yükseltmesinden biri seçilir.
## Kartların çerçeve rengi nadirliği gösterir (sıradan/nadir/epik/efsanevi).
## Malzemeyle yenileme (reroll) yapılabilir; ücret her kullanımda artar.

signal finished

const TABLE_PATH := "res://data/upgrades/upgrade_table.tres"
const OPTION_COUNT := 4

var _table: UpgradeTable
var _options: Array[Dictionary] = []
var _wave_reward: bool = false   ## şu anki seçim dalga ödülü mü (seviye atlama değil)

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var cards_box: HBoxContainer = %Cards
@onready var reroll_button: Button = %RerollButton
@onready var materials_label: Label = %MaterialsLabel


func _ready() -> void:
	visible = false
	_table = load(TABLE_PATH) as UpgradeTable
	reroll_button.pressed.connect(_on_reroll)


## Bekleyen tüm seviye atlamaları bitince `finished` yayılır.
func open() -> void:
	visible = true
	TutorialHint.show_once(self, "levelup", tr("HINT_LEVELUP"))
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	_next()


func _next() -> void:
	if RunState.pending_level_ups <= 0 and RunState.pending_wave_rewards <= 0:
		visible = false
		finished.emit()
		return
	_wave_reward = RunState.pending_level_ups <= 0
	if _wave_reward:
		title_label.text = tr("WAVE_REWARD_TITLE").format({"n": RunState.wave - 1})
		subtitle_label.text = tr("WAVE_REWARD_SUBTITLE")
		_roll()
		return
	var reached := RunState.level - RunState.pending_level_ups + 1
	title_label.text = tr("LEVELUP_TITLE").format({"n": reached})
	subtitle_label.text = tr("LEVELUP_SUBTITLE") + (
		"  (" + tr("LEVELUP_REMAINING").format({"n": RunState.pending_level_ups}) + ")" if RunState.pending_level_ups > 1 else "")
	_roll()


func _roll() -> void:
	var luck := 0.0
	var player := Game.get_player()
	if player:
		luck = player.stats.luck
	# Dalga ödülü biraz daha nadir seçenekler sunar
	var wave_for_rarity := RunState.wave + (3 if _wave_reward else 0)
	_options = _table.roll_options(OPTION_COUNT, wave_for_rarity, luck, RunState.rng)
	_build_cards()
	_refresh_reroll()


func _build_cards() -> void:
	for c in cards_box.get_children():
		c.queue_free()
	for i in _options.size():
		var opt := _options[i]
		var rarity: int = opt["rarity"]
		var stat: StringName = opt["stat"]
		var amount: float = opt["amount"]
		var color: Color = GameConst.RARITY_COLORS[rarity]
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 300)
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s\n\n%s\n\n%s" % [tr(GameConst.RARITY_KEYS[rarity]).to_upper(),
				tr(GameConst.STAT_NAME_KEYS[stat]), format_stat(stat, amount)]
		b.add_theme_font_size_override("font_size", 30)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, Color.WHITE)
		b.add_theme_color_override("font_outline_color", Color("2b1d2e"))
		b.add_theme_constant_override("outline_size", 8)
		b.add_theme_stylebox_override("normal", _card_style(color, 0.0))
		b.add_theme_stylebox_override("hover", _card_style(color, 0.12))
		b.add_theme_stylebox_override("pressed", _card_style(color, 0.25))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_choose.bind(i))
		cards_box.add_child(b)
		# Kartlar sırayla belirsin
		b.modulate.a = 0.0
		b.scale = Vector2(0.9, 0.9)
		var tw := b.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.12)


func _card_style(color: Color, lighten: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2c48").lightened(lighten)
	sb.border_color = color
	sb.set_border_width_all(7)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 6)
	return sb


func _choose(index: int) -> void:
	var opt := _options[index]
	RunState.apply_upgrade(opt["stat"], opt["amount"])
	if _wave_reward:
		RunState.pending_wave_rewards -= 1
	else:
		RunState.pending_level_ups -= 1
	RunState.levelup_reroll_count = 0
	Settings.vibrate(20)
	_next()


func _on_reroll() -> void:
	var cost := _table.reroll_cost(RunState.wave, RunState.levelup_reroll_count)
	if RunState.spend_materials(cost):
		RunState.levelup_reroll_count += 1
		_roll()


func _refresh_reroll() -> void:
	var cost := _table.reroll_cost(RunState.wave, RunState.levelup_reroll_count)
	reroll_button.text = tr("LEVELUP_REROLL").format({"c": cost})
	reroll_button.disabled = RunState.materials < cost
	materials_label.text = tr("HUD_MATERIALS").format({"n": RunState.materials})


## "+5%", "+3", "-10%" gibi
static func format_stat(stat: StringName, amount: float) -> String:
	var sign_str := "+" if amount >= 0.0 else "-"
	var v := absf(amount)
	var num := str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
	if stat in GameConst.PERCENT_STATS or stat == &"pickup_range":
		return "%s%s%%" % [sign_str, num]
	return sign_str + num
