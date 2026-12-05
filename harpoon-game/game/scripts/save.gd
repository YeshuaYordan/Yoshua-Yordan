extends RefCounted
## Reads and writes the save file (JSON) on the phone.

const DEFAULT_PATH := "user://save.json"


static func load_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


static func save_data(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	# write to a temp file first, then swap, so a crash never leaves a half-written save
	return DirAccess.rename_absolute(tmp, path) == OK
