extends Node
class_name SaveManager

const SAVE_PATH := "user://gsl27_career_save.json"
const SAVE_VERSION := 1

signal save_completed
signal save_failed(reason: String)

func save_career(career_data: Dictionary) -> bool:
	var payload := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"career": career_data
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		save_failed.emit("Could not open save file for writing.")
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	save_completed.emit()
	return true

func load_career() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		save_failed.emit("Could not open save file for reading.")
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		save_failed.emit("Save file is invalid.")
		return {}
	var payload: Dictionary = parsed
	if int(payload.get("version", 0)) != SAVE_VERSION:
		save_failed.emit("Save version is not supported.")
		return {}
	var career: Variant = payload.get("career", {})
	if typeof(career) != TYPE_DICTIONARY:
		save_failed.emit("Career data is invalid.")
		return {}
	return career

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return true
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	return error == OK
