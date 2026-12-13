extends RefCounted

# No object deserialization. A truncated payload must not replace a good save.
var folder := "user://"
const SLOTS = ["manual", "auto0", "auto1", "auto2"]

func write(state: Dictionary, manual := false) -> bool:
	var path := folder + ("manual" if manual else "auto%d" % (int(state.day) % 3))
	var data := var_to_bytes({"written":Time.get_unix_time_from_system(),"state":state})
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_line("PTP1:" + Marshalls.raw_to_base64(data).sha256_text())
	file.store_buffer(data)
	file.close()
	if read_slot(path + ".tmp").is_empty():
		return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

func read_slot(path: String) -> Dictionary:
	return envelope(path).get("state",{})

func envelope(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > 4000000:
		return {}
	var header := file.get_line()
	var data := file.get_buffer(file.get_length() - file.get_position())
	if data.is_empty() or header != "PTP1:" + Marshalls.raw_to_base64(data).sha256_text():
		return {}
	var result = bytes_to_var(data)
	if result is Dictionary and result.get("state") is Dictionary and result.state.get("version") == 1 and result.state.has("shops"):
		return result
	return {}

func load_latest(manual := false) -> Dictionary:
	var latest := {}
	var timestamp := -1.0
	for slot in SLOTS:
		if manual and slot != "manual":
			continue
		var path: String = folder + slot
		var candidate := envelope(path)
		if not candidate.is_empty() and candidate.written > timestamp:
			timestamp = candidate.written
			latest = candidate.state
	return latest
