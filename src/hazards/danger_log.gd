class_name DangerLog
## Tehlike mekaniklerinin ilk tetiklenişini bir kez loglar (CI testleri bu satırları arar).

static var _seen: Dictionary = {}


static func once(key: String, msg: String) -> void:
	if _seen.has(key):
		return
	_seen[key] = true
	print(msg)
