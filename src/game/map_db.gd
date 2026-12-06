class_name MapDB
extends RefCounted
## Harita kataloğu: res://data/maps/<id>.tres

const IDS := ["city", "hospital", "mall", "forest", "highway"]
const DEFAULT_ID := "city"

static var _cache: Dictionary = {}


static func get_map(id: String) -> MapTheme:
	if not id in IDS:
		id = DEFAULT_ID
	if not _cache.has(id):
		_cache[id] = load("res://data/maps/%s.tres" % id) as MapTheme
	return _cache[id]
