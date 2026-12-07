class_name GameArgs
extends RefCounted
## Test/CI argümanları: komut satırı (-- --test-wave=8) + Web'de adres çubuğu (?test-wave=8&god&perf).
## Web parametreleri performans ölçümü ve hızlı deneme içindir.

static var _args: PackedStringArray = PackedStringArray()
static var _loaded: bool = false


static func user() -> PackedStringArray:
	if not _loaded:
		_loaded = true
		_args = OS.get_cmdline_user_args()
		if OS.has_feature("web"):
			var q: Variant = JavaScriptBridge.eval("window.location.search", true)
			if q is String and (q as String).length() > 1:
				for part in (q as String).substr(1).split("&", false):
					var p := part.uri_decode()
					_args.append(p if p.begins_with("--") else "--" + p)
	return _args


static func has(flag: String) -> bool:
	return flag in user()


## --anahtar=değer biçimindeki argümanın değeri (yoksa def)
static func value(key: String, def: String = "") -> String:
	for a in user():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def
