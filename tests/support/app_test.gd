class_name AppTest
extends GutTest
## Opens the real game scene and finds its buttons, for tests that play through them.

const SAVE := "user://test_app.save"

var _main: Main


func before_each() -> void:
	SaveFile.settings = "user://test_settings.cfg"
	SaveFile.delete_game(SAVE)
	# tests/test_walkthrough.gd turns it on.
	SaveFile.set_walkthrough_on(false)
	_main = _open_app()


func after_all() -> void:
	SaveFile.delete_game(SAVE)


func _open_app() -> Main:
	var main: Main = load("res://game/main.tscn").instantiate()
	main.save_path = SAVE
	add_child_autofree(main)
	return main


func _buttons() -> Array:
	return _main.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion()
	)


## A button by its words, or the row that has them as its name.
func _find(words: String) -> Button:
	for button: Button in _buttons():
		if button.get_parent() is ActionRow and words in button.get_parent().title:
			return button
		var labels := button.find_children("*", "Label", true, false)
		if labels and words.to_upper() in labels[0].text:
			return button
	return null


## A node of the tree that is open. See DistrictTree and ResearchSheet for the ids.
func _node(id: String) -> Button:
	var view: TreeView = _main._sheet.find_children("*", "TreeView", true, false)[0]
	return view.button(id)


func _facts() -> Array:
	return _buttons().filter(func(b: Button) -> bool: return b is Fact)


func _fact(title: String) -> Fact:
	for fact: Fact in _facts():
		if fact.title == title:
			return fact
	return null


func _press(words: String) -> void:
	var button := _find(words)
	assert_not_null(button, words)
	if button:
		assert_false(button.disabled, words)
		button.pressed.emit()


## A move on the strip: its cell brings up what it does, and the button there makes it.
func _take(words: String) -> void:
	_press(words)
	var row := _main._notes._row
	assert_not_null(row, words)
	if row:
		assert_false(row.button.disabled, words)
		row.button.pressed.emit()


func _touch(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		get_viewport().push_input(touch, true)


func _start() -> void:
	_press("Lagoon Network")
	_press("Start")
	_press("Done")
	assert_true(_main.state.alerts.is_empty())
