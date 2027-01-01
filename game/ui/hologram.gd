class_name Hologram
extends ColorRect
## The advisor's face. It blinks, looks around and floats, and its lips follow a voice.

## Shapes of the mouth a second in lips.json, which art/advisor/speak.py writes.
const SHAPES := 30.0
const BLINK := 0.27
## She speaks a little more clearly than people do, because she is small on the screen.
const OPEN := 1.3
## How far the left brow, the right brow and the corners of the mouth go up.
const MOODS := {
	"calm": Vector3(0.0, 0.0, 0.6),
	"idea": Vector3(1.2, 3.2, 1.6),
	"warn": Vector3(2.4, 2.4, -0.6),
	"pleased": Vector3(1.6, 1.6, 2.8),
}

static var _lips: Dictionary = preload("res://assets/advisor/lips.json").data

var _seconds := 0.0
var _next_blink := 1.0
var _next_look := 1.5
var _line := ""
var _spoken := 0.0
var _mood := MOODS.calm as Vector3
var _mood_now := MOODS.calm as Vector3
var _gaze := 0.0
var _gaze_now := 0.0
var _talk := 0.0
var _mouth := Vector2.ZERO
var _paint := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = preload("res://game/ui/hologram.gdshader")
	_paint.set_shader_parameter("face", preload("res://assets/advisor/face.png"))
	material = _paint


static func seconds_of(line: String) -> float:
	return _lips[line].seconds


func use_tint(tint: Color) -> void:
	_paint.set_shader_parameter("tint", tint)


func start(line: String, mood: String) -> void:
	_line = line
	_mood = MOODS[mood]
	# She never blinks in the middle of appearing.
	_next_blink = _seconds + 0.9


## Moves the face to how far the voice is, in seconds.
func show_at(spoken: float, delta: float) -> void:
	_seconds += delta
	_spoken = spoken
	var is_talking := spoken >= 0.0 and spoken < seconds_of(_line)
	var target := _shape() if is_talking else Vector2.ZERO
	_mouth = _mouth.lerp(target, 1.0 - exp(-40.0 * delta))
	_talk = lerpf(_talk, 1.0 if is_talking else 0.0, 1.0 - exp(-7.0 * delta))
	var nod := 1.6 * maxf(0.0, sin(_seconds * 3.3)) * _talk
	var wanted := Vector3(_mood.x + nod, _mood.y + nod, _mood.z * (1.0 - 0.35 * _talk))
	_mood_now = _mood_now.lerp(wanted, 1.0 - exp(-7.0 * delta))
	if _seconds > _next_look:
		_gaze = [0.0, 0.0, 1.5, -1.5].pick_random()
		_next_look = _seconds + randf_range(0.8, 2.5)
	_gaze_now = lerpf(_gaze_now, _gaze, 1.0 - exp(-30.0 * delta))
	if _seconds > _next_blink + BLINK:
		_next_blink = _seconds + randf_range(1.8, 4.5)
	_paint.set_shader_parameter("seconds", _seconds)
	_paint.set_shader_parameter("parted", _mouth.x * OPEN)
	_paint.set_shader_parameter("rounded", _mouth.y)
	_paint.set_shader_parameter("mood", _mood_now)
	_paint.set_shader_parameter("gaze", _gaze_now)
	_paint.set_shader_parameter("blink", _lid())
	_paint.set_shader_parameter("pose", _pose())


func _shape() -> Vector2:
	var lips: Dictionary = _lips[_line]
	var at := _spoken * SHAPES
	var first := mini(int(at), lips.open.size() - 1)
	var second := mini(first + 1, lips.open.size() - 1)
	var part := clampf(at - first, 0.0, 1.0)
	return Vector2(
		lerpf(lips.open[first], lips.open[second], part),
		lerpf(lips["round"][first], lips["round"][second], part)
	)


func _lid() -> float:
	var part := clampf((_seconds - _next_blink) / BLINK, 0.0, 1.0)
	return pow(maxf(sin(part * PI), 0.0), 0.7)


func _pose() -> Vector4:
	var t := _seconds
	return Vector4(
		4.2 * sin(t * 0.62) + 1.4 * _talk * sin(t * 2.1),
		2.2 * sin(t * 0.9 + 1.0) + 1.5 * _talk * sin(t * 2.9),
		0.016 * sin(t * 0.8 + 0.6) + 0.006 * _talk * sin(t * 2.4),
		2.6 * sin(t * 1.15)
	)
