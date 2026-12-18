extends RefCounted
## Keep serialization independent from the scene tree and the audio driver.
const DEFAULT := {
	"language": "zh", "master_volume": 1.0, "bgm_volume": 1.0, "sfx_volume": 1.0,
	"screen_shake": true, "best_score": 0, "best_wave": 0, "victories": 0
}
const BUSES := {"master_volume": &"Master", "bgm_volume": &"BGM", "sfx_volume": &"SFX"}

static func read(path: String) -> Dictionary:
	var clean := DEFAULT.duplicate()
	if path.is_empty() or not FileAccess.file_exists(path):
		return clean
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > 65536:
		return clean
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return clean
	var raw: Dictionary = json.data
	if raw.get("language") in ["zh","en"]:
		clean.language = raw.language
	if raw.get("screen_shake") is bool:
		clean.screen_shake = raw.screen_shake
	for key in BUSES:
		var n = raw.get(key)
		if (n is float or n is int) and is_finite(n):
			clean[key] = clampf(n, 0, 1)
	for key in ["best_score","best_wave","victories"]:
		var n = raw.get(key)
		if (n is float or n is int) and is_finite(n) and n >= 0 and n < 9e15:
			clean[key] = int(n)
	return clean

static func _store(path: String, contents: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(contents)
	file.flush()
	var result := file.get_error()
	file.close()
	return result

static func write(path: String, data: Dictionary, web := OS.has_feature("web"),
		rename_file: Callable = DirAccess.rename_absolute) -> Error:
	if path.is_empty():
		return OK # In-memory mode for scripted gameplay and captures.
	var contents := JSON.stringify(data, "  ") + "\n"
	var tmp := path + ".tmp"
	var result := _store(tmp,contents)
	if result != OK:
		return result
	var source := ProjectSettings.globalize_path(tmp)
	result = rename_file.call(source,ProjectSettings.globalize_path(path))
	if result != OK and web:
		# Some browser filesystems support writes but reject atomic replacement.
		# Keep the staged copy if the direct write also fails.
		result = _store(path,contents)
		if result == OK:
			DirAccess.remove_absolute(source)
	return result
