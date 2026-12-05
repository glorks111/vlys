class_name IntermissionPanel
extends Control
## Geçici dalga arası paneli. Aşama 5-6'da yerini level-up ve mağaza ekranlarına bırakacak;
## oyun sonu (zafer/yenilgi) mesajı için kullanılmaya devam edecek.

signal continue_pressed

@onready var title_label: Label = %TitleLabel
@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	visible = false
	continue_button.pressed.connect(_on_continue)


func show_message(title: String, button_text: String) -> void:
	title_label.text = title
	continue_button.text = button_text
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _on_continue() -> void:
	visible = false
	continue_pressed.emit()
