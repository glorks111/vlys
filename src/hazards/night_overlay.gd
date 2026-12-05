class_name NightOverlay
extends CanvasLayer
## Kademe 4: gece dalgası. Ekran kararır, yalnızca oyuncunun etrafındaki fener ışığı görünür.

const SHADER := preload("res://src/hazards/night.gdshader")

var vision_radius: float = 420.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _strength: float = 0.0
var _target: float = 0.0


func _ready() -> void:
	layer = 5
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)
	_rect.visible = false


func set_night(on: bool, instant: bool = false) -> void:
	_target = 1.0 if on else 0.0
	if instant:
		_strength = _target
	_rect.visible = _strength > 0.0 or on


func is_night() -> bool:
	return _target > 0.0


func _process(delta: float) -> void:
	if not _rect.visible:
		return
	_strength = move_toward(_strength, _target, delta * 0.8)
	if _strength <= 0.0 and _target <= 0.0:
		_rect.visible = false
		return
	var player := Game.get_player()
	if player == null:
		return
	var xf := player.get_global_transform_with_canvas()
	var zoom := player.get_viewport().get_canvas_transform().get_scale().x
	_mat.set_shader_parameter("center", xf.origin)
	_mat.set_shader_parameter("radius", vision_radius * zoom)
	_mat.set_shader_parameter("rect_size", _rect.size)
	_mat.set_shader_parameter("strength", _strength)
