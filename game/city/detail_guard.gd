class_name DetailGuard
extends RefCounted
## Watches the frame rate and says when the city should drop some detail to stay smooth.

const WARM_UP := 4.0
const WINDOW := 3.0
const SLOWEST := 40.0
const STEPS := 3

var step := 0

var _time := -WARM_UP
var _frames := 0


## Call once a frame. Returns true when it is time to go one step down.
func read(delta: float) -> bool:
	_time += delta
	if _time <= 0.0 or step >= STEPS:
		return false
	_frames += 1
	if _time < WINDOW:
		return false
	var rate := _frames / _time
	_time = 0.0
	_frames = 0
	if rate >= SLOWEST:
		return false
	step += 1
	return true
