class_name IntermissionPanel
extends Control
## Oyun sonu paneli (zafer / yenilgi). Zaferde ikinci buton: Sonsuz Mod.

signal continue_pressed
signal secondary_pressed

@onready var title_label: Label = %TitleLabel
@onready var continue_button: Button = %ContinueButton


var _secondary: Button
var _extra: Button
var _extra_action: Callable


func _ready() -> void:
	visible = false
	continue_button.pressed.connect(_on_continue)
	_secondary = UiKit.button("", 30, continue_button.custom_minimum_size, Color("b0482a"))
	_secondary.visible = false
	_secondary.pressed.connect(_on_secondary)
	continue_button.get_parent().add_child(_secondary)
	_extra = UiKit.button("", 26, Vector2(continue_button.custom_minimum_size.x, 70), Color("2f8f4e"))
	_extra.visible = false
	_extra.pressed.connect(func() -> void:
		if _extra_action.is_valid():
			_extra.disabled = true
			await _extra_action.call()
			_extra.disabled = false)
	continue_button.get_parent().add_child(_extra)
	continue_button.get_parent().move_child(_extra, continue_button.get_index())


## Ek buton (ör. "▶ Reklam izle: elmas x2"); boş metin gizler
func set_extra(text: String, action: Callable) -> void:
	_extra.text = text
	_extra_action = action
	_extra.visible = text != ""


func show_message(title: String, button_text: String, secondary_text: String = "") -> void:
	title_label.text = title
	continue_button.text = button_text
	_secondary.text = secondary_text
	_secondary.visible = secondary_text != ""
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _on_continue() -> void:
	visible = false
	_extra.visible = false
	continue_pressed.emit()


func _on_secondary() -> void:
	visible = false
	secondary_pressed.emit()
