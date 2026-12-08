class_name UiClicker
extends Node
## Yalnızca test/CI: --ui-auto ile dalga arası ekranlarını GERÇEK arayüz üzerinden (buton sinyalleriyle) geçer:
## level-up kartı, Boss Sandığı "AL", mağaza "sonraki dalga". --auto'nun aksine ekranlar gerçekten açılır;
## böylece yalnızca arayüzde olan hatalar (boş/siyah ekranda takılma) yakalanır.
## Dalga arasında 4 sn boyunca hiçbir ekran açık değilse "[Vlys] UI: takıldı" yazar.

var game: Node
var _t: float = 0.0
var _idle: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or game == null:
		return
	_t = 0.35
	if _press_in(game.level_up_screen, func(b: Button) -> bool: return b != game.level_up_screen.reroll_button):
		_idle = 0.0
		return
	if game.boss_chest_screen.visible:
		_idle = 0.0
		var take := tr("BOSS_CHEST_TAKE")
		if not _press_in(game.boss_chest_screen, func(b: Button) -> bool: return b.text == take):
			_press_in(game.boss_chest_screen, func(b: Button) -> bool: return b == game.boss_chest_screen._skip)
		return
	if game.shop.visible:
		_idle = 0.0
		print("[Vlys] UI: mağazadan sonraki dalgaya geçildi")
		game.shop._go.pressed.emit()
		return
	if game.state == game.State.INTERMISSION and not get_tree().paused:
		_idle += 0.35
		if _idle >= 1.5 and _idle < 1.9:   # bilinmeyen açılır pencere (lanet teklifi vb.): ilk butona bas
			for c in game.get_node("UI").get_children():
				if c != game.hud and c is Control and (c as Control).visible and _press_in(c, func(_b: Button) -> bool: return true):
					print("[Vlys] UI: açılır pencere geçildi: %s" % c.name)
					_idle = 0.0
					return
		if _idle >= 4.0:
			_idle = -1000.0   # bir kez yaz
			var shown := []
			for c in game.get_node("UI").get_children():
				if c is CanvasItem and (c as CanvasItem).visible:
					shown.append(c.name)
			print("[Vlys] UI: takıldı | dalga: %d | açık: %s" % [RunState.wave, str(shown)])
	else:
		_idle = 0.0


## Kökün altındaki ilk görünür, etkin ve koşulu sağlayan butona basar
func _press_in(root: Control, ok: Callable) -> bool:
	if root == null or not root.visible:
		return false
	var b := _find(root, ok)
	if b == null:
		return false
	b.pressed.emit()
	return true


func _find(n: Node, ok: Callable) -> Button:
	for c in n.get_children():
		if c is Button and (c as Button).is_visible_in_tree() and not (c as Button).disabled and ok.call(c):
			return c
		var r := _find(c, ok)
		if r:
			return r
	return null
