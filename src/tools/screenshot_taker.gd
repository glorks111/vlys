extends Node
## Yalnızca test/CI için: komut satırında --shot=<dosya>@<kare> verilirse o karede ekran görüntüsü kaydeder.
## Örnek: godot res://src/tools/gallery.tscn -- --shot=/tmp/a.png@30 --shot=/tmp/b.png@90
## Argüman yoksa hiçbir şey yapmaz (normal oyunda etkisiz).

var _shots: Array = []   # [[path, frame]]
var _frame: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			var spec := arg.substr(7)
			var at := spec.rfind("@")
			if at > 0:
				_shots.append([spec.substr(0, at), spec.substr(at + 1).to_int()])
	set_process(not _shots.is_empty())


func _process(_delta: float) -> void:
	_frame += 1
	for s in _shots.duplicate():
		if _frame >= int(s[1]):
			_shots.erase(s)
			_capture(str(s[0]))
	if _shots.is_empty():
		set_process(false)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	var img := tex.get_image() if tex else null
	if img == null or img.is_empty():
		print("[Vlys] Ekran görüntüsü alınamadı (görüntü yok): ", path)
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	print("[Vlys] Ekran görüntüsü: %s (%s)" % [path, error_string(err)])
