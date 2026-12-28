class_name DrawLimitMeter
extends RefCounted
## Decides when the frame rate has dropped, from one frame rate reading per step.

const SMOOTH_FPS := 55.0
const PLAYABLE_FPS := 30.0
const MOST_BUILDINGS := 20000
## Slow readings needed in a row, so one hiccup doesn't end the test.
const SLOW_READINGS := 2

## The most buildings shown at each speed, or -1 until that is known.
var smooth_count := -1
var playable_count := -1
var finished := false

var _last_smooth := 0
var _last_playable := 0
var _slow := 0


## Takes the frame rate measured with this many buildings. Returns how many to add next.
func read(fps: float, count: int) -> int:
	if fps >= SMOOTH_FPS and smooth_count < 0:
		_last_smooth = count
	if fps >= PLAYABLE_FPS:
		_last_playable = count
	var target := PLAYABLE_FPS if smooth_count >= 0 else SMOOTH_FPS
	if fps < target:
		_slow += 1
		if _slow < SLOW_READINGS:
			return 0
		_slow = 0
		if smooth_count < 0:
			smooth_count = _last_smooth
			return 0
		playable_count = _last_playable
		finished = true
		return 0
	_slow = 0
	if count >= MOST_BUILDINGS:
		if smooth_count < 0:
			smooth_count = count
		playable_count = count
		finished = true
		return 0
	return clampi(roundi(count * 0.15), 20, MOST_BUILDINGS - count)
