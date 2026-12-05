extends Node
## Genel amaçlı nesne havuzu (object pooling).
## Mermi, düşman, malzeme, hasar sayısı gibi sık oluşturulan nesneler yok edilmez, saklanıp yeniden kullanılır.
##
## Kullanım:
##   var bullet := Pools.spawn(BULLET_SCENE, projectiles_root) as Bullet
##   bullet.global_position = muzzle
##   ...
##   Pools.despawn(bullet)   # queue_free() yerine!
##
## Havuzlanan sahnelerde isteğe bağlı iki metot olabilir:
##   func on_spawn() -> void    # durum sıfırlama (can, hız, zamanlayıcı...)
##   func on_despawn() -> void  # temizlik

const META_KEY := &"_pool_key"
const META_PARKED := &"_pool_parked"

var _pools: Dictionary = {}   # scene path -> Array[Node]


func spawn(scene: PackedScene, parent: Node) -> Node:
	var key := scene.resource_path
	var stack: Array = _pools.get(key, [])
	var node: Node = null
	while not stack.is_empty():
		var candidate: Node = stack.pop_back()
		if is_instance_valid(candidate):
			node = candidate
			break
	if node == null:
		node = scene.instantiate()
		node.set_meta(META_KEY, key)
		parent.add_child(node)
	else:
		if node.get_parent() != parent:
			node.reparent(parent, false)
		node.process_mode = Node.PROCESS_MODE_INHERIT
		if node is CanvasItem:
			(node as CanvasItem).visible = true
	node.set_meta(META_PARKED, false)
	# Fizik enterpolasyonu açık: çağıran konumu ayarladıktan sonra eski konumdan "kayma" olmasın
	node.reset_physics_interpolation.call_deferred()
	if node.has_method("on_spawn"):
		node.call("on_spawn")
	return node


func despawn(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if not node.has_meta(META_KEY):
		node.queue_free()
		return
	if node.get_meta(META_PARKED, false):
		return   # iki kez despawn edilmesin
	node.set_meta(META_PARKED, true)
	if node.has_method("on_despawn"):
		node.call("on_despawn")
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	# Fizik geri çağrısı içinde olabiliriz; devre dışı bırakmayı ertele.
	_park.call_deferred(node)


## Bir oyun başlamadan önce havuzu önceden doldurur (ilk dalgadaki takılmayı önler).
func prewarm(scene: PackedScene, count: int, parent: Node) -> void:
	var tmp: Array[Node] = []
	for i in count:
		tmp.append(spawn(scene, parent))
	for n in tmp:
		despawn(n)


## Sahne değişince çağrılır; sahneyle birlikte yok olan nesnelere referans tutmayalım.
func clear_all() -> void:
	_pools.clear()


func _park(node: Node) -> void:
	if not is_instance_valid(node) or not node.get_meta(META_PARKED, false):
		return   # bu arada yeniden spawn edilmiş
	node.process_mode = Node.PROCESS_MODE_DISABLED
	var key: String = node.get_meta(META_KEY)
	if not _pools.has(key):
		_pools[key] = []
	_pools[key].append(node)
