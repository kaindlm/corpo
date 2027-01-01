class_name Advisor
extends PanelContainer
## A hologram above the turn button. It says in a few words what the player is short of, then
## leaves, or stays to show a step of the walkthrough. art/advisor films a sheet for each line.

## When it goes by itself or at a tap, but not when "leave" sends it away.
signal dismissed(line: String, tapped: bool)

const GROUP := "advisor"
const SHEET := "res://assets/advisor/%s.jpg"
## The same words are in art/advisor/lines.json, which the lips follow.
const LINES := {
	"cash": "We can’t afford that.",
	"materials": "We need more materials.",
	"science": "We need more science.",
	"influence": "We need more influence.",
	"schemed": "One scheme a quarter. Legal insists.",
	"truce": "We signed a truce.",
	"no_team": "We have no mercs.",
	"no_strike": "They have to be on strike first.",
	"grudge": "They still won’t deal with us.",
	"lab_busy": "The lab is busy.",
	"power": "We need more power.",
	"lab_idle": "The lab has nothing to do.",
	"goal": "Own seven districts and we win.",
	"own": "This one is ours. Open it.",
	"price": "The more we charge, the angrier they get.",
	"for_sale": "The dashed ones are for sale.",
	"lab": "Give the lab a project.",
	"end": "That’s all for this quarter.",
	"war": "We’re at war. Give the mercs a plan.",
	"protest": "They’re protesting. We could apologize.",
	"upgrade": "We can afford an upgrade.",
	"rival": "See what the other side is up to.",
	"mercs": "Hire mercs here, before a war.",
	"election": "An election is next. Buy some votes.",
}
const SHORTAGES: Array[String] = ["cash", "materials", "science", "influence", "power"]
## Lines that borrow the film of another one, which has nearly the same words.
const BORROWED := {"science": "materials", "influence": "materials"}
const TINTS := {"lagoon": Color(1.0, 0.2, 0.5), "bridge": Color(0.1, 0.65, 1.0)}
const FACE := Vector2(278, 226)
const WORDS_HEIGHT := 86.0
const MARGIN := 14
const COLUMNS := 8
const FRAMES := 48
const FRAMES_A_SECOND := 15.0
## The lips start a little late, and the letters appear with them.
const FIRST_WORD := 0.25
## Frames until the lips have closed after the last word.
const CLOSING := 3

var line := ""

var _corp := "lagoon"
var _seconds := 0.0
var _is_loading := false
var _stays := false
var _material := ShaderMaterial.new()
var _words := Look.paragraph("", Look.BODY)


func _init() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rows := Look.column(0)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := ColorRect.new()
	face.custom_minimum_size = FACE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = preload("res://game/ui/hologram.gdshader")
	face.material = _material
	rows.add_child(face)
	_words.custom_minimum_size = Vector2(FACE.x - 2 * MARGIN, WORDS_HEIGHT)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Otherwise a word that has to wrap jumps to the next line halfway through.
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", MARGIN)
	margin.add_theme_constant_override("margin_right", MARGIN)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_words)
	rows.add_child(margin)
	add_child(rows)
	hide()


func use_corp(corp: String) -> void:
	_corp = corp
	leave()


## Says a line and stays until it is tapped or sent away.
func teach(which: String) -> void:
	say(which)
	_stays = true


func say(which: String) -> void:
	line = which
	_stays = false
	_seconds = 0.0
	_words.text = LINES[which]
	_words.add_theme_color_override("font_color", Look.text)
	_words.visible_characters = 0
	_material.set_shader_parameter("tint", TINTS[_corp])
	var frame := Frame.new(Look.WARNING if which in SHORTAGES else Look.me, Color("07060a"), 2)
	frame.cut = 14
	add_theme_stylebox_override("panel", frame)
	# Loading takes a moment on a phone, so it must not hold up the game.
	_is_loading = ResourceLoader.load_threaded_request(_film()) == OK
	hide()


func leave() -> void:
	line = ""
	_is_loading = false
	hide()
	_material.set_shader_parameter("sheet", null)


func _gui_input(event: InputEvent) -> void:
	# Leaving on the way down would let the rest of the tap through to the map.
	if event is InputEventMouseButton and not event.pressed:
		_dismiss(true)


func _dismiss(tapped: bool) -> void:
	var said := line
	leave()
	dismissed.emit(said, tapped)


func _process(delta: float) -> void:
	if _is_loading:
		_finish_loading()
		return
	if not visible:
		return
	_seconds += delta
	var frame := int(_seconds * FRAMES_A_SECOND)
	if _stays:
		# Once the words are out, the quiet end of the film plays back and forth.
		var quiet := FIRST_WORD * FRAMES_A_SECOND + _words.text.length() + CLOSING
		var from := mini(int(quiet), FRAMES - 1)
		if frame > from:
			frame = from + pingpong(frame - from, FRAMES - 1 - from)
	elif frame >= FRAMES:
		_dismiss(false)
		return
	_material.set_shader_parameter(
		"frame", Vector2(frame % COLUMNS, floori(frame / float(COLUMNS)))
	)
	_words.visible_characters = maxi(0, int((_seconds - FIRST_WORD) * FRAMES_A_SECOND))


func _film() -> String:
	return SHEET % BORROWED.get(line, line)


func _finish_loading() -> void:
	var status := ResourceLoader.load_threaded_get_status(_film())
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_is_loading = false
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_material.set_shader_parameter("sheet", ResourceLoader.load_threaded_get(_film()))
		_material.set_shader_parameter("frame", Vector2.ZERO)
		show()
