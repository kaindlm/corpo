class_name SaveFile
extends RefCounted
## Keeps the current game and the settings between launches.

const GAME := "user://game.save"

## Tests and screenshots point this at another file, so they never change real settings.
static var settings := "user://settings.cfg"


static func save_game(state: GameState, path := GAME) -> void:
	# Write a new file first, so a crash halfway can't ruin the old one.
	var temporary := path + ".new"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_error("Could not save the game: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var(state.to_data())
	file.close()
	DirAccess.rename_absolute(temporary, path)


## Returns null if there is no game to continue.
static func load_game(path := GAME) -> GameState:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return null
	var data: Variant = file.get_var()
	return GameState.from_data(data) if data is Dictionary else null


static func delete_game(path := GAME) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func is_music_on() -> bool:
	return _setting("sound", "music")


static func set_music_on(on: bool) -> void:
	_set_setting("sound", "music", on)


## Whether the advisor says her lines out loud.
static func is_voice_on() -> bool:
	return _setting("sound", "voice")


static func set_voice_on(on: bool) -> void:
	_set_setting("sound", "voice", on)


## Whether the next new game starts with the walkthrough.
static func is_walkthrough_on() -> bool:
	return _setting("game", "walkthrough")


static func set_walkthrough_on(on: bool) -> void:
	_set_setting("game", "walkthrough", on)


## Every setting is on until the player turns it off.
static func _setting(section: String, key: String) -> bool:
	var config := ConfigFile.new()
	config.load(settings)
	return config.get_value(section, key, true)


static func _set_setting(section: String, key: String, on: bool) -> void:
	var config := ConfigFile.new()
	config.load(settings)
	config.set_value(section, key, on)
	config.save(settings)
