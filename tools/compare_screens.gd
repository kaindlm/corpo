extends SceneTree
## Compares build/screens/ with the approved images in tests/screens/.
## Exits with 1 and saves before, after and difference images if a screen changed.

const Compare := preload("res://tools/screen_diff.gd")
const APPROVED := "res://tests/screens/"
const CURRENT := "res://build/screens/"
const REPORT := "res://build/screen-changes/"


func _init() -> void:
	var names := {}
	for folder: String in [APPROVED, CURRENT]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".png"):
				names[file] = true
	if names.is_empty():
		printerr("No screens found. Run tools/screenshot.sh first.")
		quit(1)
		return
	var changed := 0
	for file: String in names:
		if not _check(file):
			changed += 1
	quit(1 if changed else 0)


func _check(file: String) -> bool:
	var before := _load(APPROVED + file)
	var after := _load(CURRENT + file)
	if before == null or after == null:
		print("%s: %s" % [file, "new screen" if before == null else "screen no longer rendered"])
		(after if before == null else before).save_png(REPORT + file)
		return false
	var share := Compare.changed_share(before, after)
	var same := share <= Compare.ALLOWED_SHARE
	print("%s: %s (%.3f%% of pixels differ)" % [file, "same" if same else "CHANGED", share * 100])
	if not same:
		Compare.side_by_side(before, after).save_png(REPORT + file)
	return same


func _load(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	return Image.load_from_file(path)
