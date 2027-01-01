class_name GrittyTest
extends Node3D
## Test app that shows the realistic look on a phone and measures what each effect costs.

## Seconds to let the frame rate settle after a change, then to measure it.
const SETTLE := 0.7
const MEASURE := 2.0
const MAP_LIMITS := Rect2(-86, -86, 218, 218)

var _meter: EffectMeter
var _gestures := GestureReader.new()
var _clock := 0.0
var _time := 0.0
var _frames := 0
var _buttons := {}
var _blocks := 1
var _area_button: Button
var _company_button: Button
var _look_button: Button
var _event_button: Button
var _block: GrittyBlock

@onready var _camera: MapCamera = $Camera
@onready var _status: Label = $Panel/Status
@onready var _controls: GridContainer = $Panel/Controls


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	GrittyView.set_up(_camera)
	_camera.limits = MAP_LIMITS
	_show_area("low")
	_gestures.panned.connect(_camera.pan)
	_gestures.pinched.connect(_on_pinched)
	for effect in GrittyBlock.EFFECTS:
		_buttons[effect] = _add_button(
			effect, func(on: bool) -> void: _block.set_effect(effect, on)
		)
	_add_button("Add a block", _on_add_block, false)
	_area_button = _add_button("", _on_next_area, false)
	_look_button = _add_button("", _on_next_look, false)
	_company_button = _add_button("Company", _on_next_company, false)
	_event_button = _add_button("", _on_next_event, false)
	_add_button("Test again", func(_on: bool) -> void: restart(), false)
	_label_buttons()
	restart()


func _exit_tree() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	_gestures.read(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_gestures.reset()


func _process(delta: float) -> void:
	_clock += delta
	_block.show_time(_clock)
	_time += delta
	if _time <= SETTLE:
		return
	_frames += 1
	if _time < SETTLE + MEASURE:
		return
	_take_reading(_frames / (_time - SETTLE))


func restart() -> void:
	# The test always measures the low income blocks, so that runs can be compared.
	if _block.level != "low" or _block.skin != 0:
		_show_area("low")
	_meter = EffectMeter.new(GrittyBlock.EFFECTS)
	_controls.hide()
	_apply()


func is_testing() -> bool:
	return not _meter.finished


func _take_reading(fps: float) -> void:
	_time = 0.0
	_frames = 0
	if _meter.finished:
		# After the test, keep showing the frame rate while the buttons are tried out.
		_show("Now: %d" % roundi(fps))
		return
	_meter.read(fps)
	_apply()
	_controls.visible = _meter.finished


func _apply() -> void:
	_time = 0.0
	_frames = 0
	for effect in GrittyBlock.EFFECTS:
		var on := effect not in _meter.turned_off
		_block.set_effect(effect, on)
		_buttons[effect].set_pressed_no_signal(on)
	_set_blocks(1 if _meter.finished else _meter.blocks)
	_show("" if _meter.finished else "Testing")


func _show(last: String) -> void:
	var lines: Array[String] = ["Frames a second"]
	lines.append_array(_meter.results)
	if last:
		lines.append(last)
	if _meter.finished:
		lines.append("%s, %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name()])
	_status.text = "\n".join(lines)


func _set_blocks(count: int) -> void:
	_blocks = count
	_block.show_blocks(count)
	# Zoom out for more than one block, so that they fill the screen.
	GrittyView.set_up_sideways(_camera, count)
	if _block.level in GrittyBlock.COMPANIES:
		_camera.size = GrittyView.LOT_SIZE * 1.3
		_camera.position += Vector3.UP * 5


func _on_add_block(_on: bool) -> void:
	_set_blocks(
		EffectMeter.BLOCKS[(EffectMeter.BLOCKS.find(_blocks) + 1) % EffectMeter.BLOCKS.size()]
	)


func _on_next_area(_on: bool) -> void:
	var levels := GrittyBlock.LEVELS.keys()
	var was_company := _block.level in GrittyBlock.COMPANIES
	_show_area(levels[(levels.find(_block.level) + 1) % levels.size()])
	for effect in GrittyBlock.EFFECTS:
		_block.set_effect(effect, _buttons[effect].button_pressed)
	if was_company:
		_set_blocks(_blocks)
	else:
		_block.show_blocks(_blocks)


func _on_next_look(_on: bool) -> void:
	var looks: Array = GrittyBlock.SKINS[_block.level]
	_show_area(_block.level, (_block.skin + 1) % looks.size())
	for effect in GrittyBlock.EFFECTS:
		_block.set_effect(effect, _buttons[effect].button_pressed)
	_block.show_blocks(_blocks)


func _on_next_event(_on: bool) -> void:
	if _block.street:
		_block.street.next_event()
		_event_button.text = "Event: " + _block.street.event


func _on_next_company(_on: bool) -> void:
	var companies := GrittyBlock.COMPANIES
	_show_area(companies[(companies.find(_block.level) + 1) % companies.size()])
	for effect in GrittyBlock.EFFECTS:
		_block.set_effect(effect, _buttons[effect].button_pressed)
	_set_blocks(1)


func _show_area(level: String, skin := 0) -> void:
	if _block:
		remove_child(_block)
		_block.free()
	_block = GrittyBlock.new()
	_block.level = level
	_block.skin = skin
	add_child(_block)
	_block.build(_camera)
	if _area_button:
		_label_buttons()


func _label_buttons() -> void:
	var company := _block.level in GrittyBlock.COMPANIES
	_area_button.text = "Area" if company else "Area: " + _block.level.replace("_", "-")
	_company_button.text = _block.level.capitalize() if company else "Company"
	_event_button.text = "No events" if company else "Event: " + _block.street.event
	_event_button.disabled = company
	_look_button.disabled = company
	_look_button.text = "Look"
	if not company:
		_look_button.text = "Look: " + _block.look_of(0).replace("_", " ")


func _on_pinched(from: Vector2, to: Vector2, factor: float) -> void:
	if _meter.finished:
		_camera.pinch(from, to, factor)


func _add_button(text: String, action: Callable, toggles := true) -> Button:
	var button: Button = CheckButton.new() if toggles else Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(290, 66)
	button.add_theme_font_size_override("font_size", 22)
	if toggles:
		button.toggled.connect(action)
	else:
		button.pressed.connect(action.bind(true))
	_controls.add_child(button)
	return button
