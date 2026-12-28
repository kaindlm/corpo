class_name EffectMeter
extends RefCounted
## Decides what the gritty block test measures next, from one frame rate reading per step.
## It adds blocks until the phone slows down, then turns the effects off one at a time there.
## Phones hide costs while they can keep up with their screen, so effects are only compared
## once it is slow.

const BLOCKS: Array[int] = [1, 4, 9, 16, 25]
const SLOW_FPS := 45.0
const NOTHING_OFF: Array[String] = []

## The state to measure now.
var blocks := 1
var turned_off := NOTHING_OFF
var finished := false
var results: Array[String] = []

var _effects: Array[String]
var _next_effect := -1


func _init(effects: Array[String]) -> void:
	_effects = effects


## Takes the frame rate measured in the current state and moves on to the next one.
func read(fps: float) -> void:
	if finished:
		return
	results.append("%s: %d" % [_label(), roundi(fps)])
	if _next_effect < 0:
		var step := BLOCKS.find(blocks) + 1
		if fps >= SLOW_FPS and step < BLOCKS.size():
			blocks = BLOCKS[step]
			return
	_next_effect += 1
	if _next_effect < _effects.size():
		turned_off = [_effects[_next_effect]]
	elif _next_effect == _effects.size():
		turned_off = _effects
	else:
		turned_off = NOTHING_OFF
		finished = true


func _label() -> String:
	if turned_off.is_empty():
		return "1 block" if blocks == 1 else "%d blocks" % blocks
	if turned_off.size() == _effects.size():
		return "All effects off"
	return "%s off" % turned_off[0]
