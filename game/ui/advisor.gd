class_name Advisor
extends PanelContainer
## A hologram above the turn button. It says in a few words what the player is short of, then
## leaves, or stays to talk the player through a step of the walkthrough, one page at a time.

## When it goes by itself or at a tap, but not when "leave" sends it away.
signal dismissed(line: String, tapped: bool)

const GROUP := "advisor"
const VOICE := "res://assets/advisor/voice/%s.ogg"
## Her name and her words, which speak.py records. A line with several pages goes on at a tap.
const SCRIPT: JSON = preload("res://assets/advisor/lines.json")
const SHORTAGES: Array[String] = ["cash", "materials", "science", "influence", "power"]
const TINTS := {"lagoon": Color(1.0, 0.2, 0.5), "bridge": Color(0.1, 0.65, 1.0)}
const FACE := Vector2(278, 226)
const WORDS_HEIGHT := 86.0
## She has more to say when she is teaching. The wider one is for what would get too tall.
const TEACHING_WIDTHS: Array[float] = [400.0, 490.0]
const TEACHING_HEIGHT := 165.0
const NEXT_HEIGHT := 44.0
const MARGIN := 14
## She appears a little before she speaks.
const FIRST_WORD := 0.25
## People read faster than she speaks, so a page is written out before she has finished it.
const READING := 1.8
## How long she stays after the last word, unless she is teaching.
const LAST_LOOK := 1.2
const MOODS := {
	"cash": "warn",
	"materials": "warn",
	"science": "warn",
	"influence": "warn",
	"power": "warn",
	"mercs": "warn",
	"protest": "warn",
	"war": "warn",
	"lab_idle": "idea",
	"price": "idea",
	"for_sale": "idea",
	"figures": "idea",
	"target": "warn",
	"anger": "warn",
	"rival": "idea",
	"election": "idea",
	"schemed": "pleased",
	"goal": "pleased",
	"end": "pleased",
	"upgrade": "pleased",
	"level": "pleased",
	"leader": "pleased",
	"captain": "pleased",
	"branch": "idea",
}

var line := ""

var _corp := "lagoon"
var _seconds := 0.0
var _stays := false
var _goes_on := false
var _page := 0
## The lines that the player has seen to the end. She only repeats their last page.
var _heard: Array[String] = []
var _face := Hologram.new()
var _voice := AudioStreamPlayer.new()
var _has_spoken := false
var _next := Look.label("Next", Look.BODY, Look.text, Look.DISPLAY_BOLD)
var _words := Look.paragraph("", Look.BODY)


func _init() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rows := Look.column(0)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.custom_minimum_size = FACE
	_face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(_face)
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
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next.custom_minimum_size.y = NEXT_HEIGHT
	_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_next)
	add_child(rows)
	add_child(_voice)
	hide()


func use_corp(corp: String) -> void:
	_corp = corp
	_heard.clear()
	leave()


static func pages(which: String) -> Array[String]:
	var found: Array[String] = []
	for page: String in SCRIPT.data.lines[which]:
		found.append(page.format({"name": SCRIPT.data.name}))
	return found


## What the sound and the lips of a page are called.
static func recording(which: String, page: int) -> String:
	return "%s_%d" % [which, page + 1] if pages(which).size() > 1 else which


## Says a line and stays until it is tapped or sent away. "goes_on" means that a tap on the last
## page is the way on.
func teach(which: String, goes_on: bool) -> void:
	_goes_on = goes_on
	_open(which, true, pages(which).size() - 1 if which in _heard else 0)


func say(which: String) -> void:
	_open(which, false, 0)


## Goes on to the next page. Returns whether there was one.
func turn_page() -> bool:
	if not visible or _page + 1 >= pages(line).size():
		return false
	_show_page(_page + 1)
	return true


func _open(which: String, stays: bool, page: int) -> void:
	line = which
	_stays = stays
	_words.add_theme_color_override("font_color", Look.text)
	_next.add_theme_color_override("font_color", Look.me)
	_words.custom_minimum_size = _room_for(which)
	_face.use_tint(TINTS[_corp])
	var frame := Frame.new(Look.WARNING if which in SHORTAGES else Look.me, Color("07060a"), 2)
	frame.cut = 14
	add_theme_stylebox_override("panel", frame)
	_show_page(page)
	show()


func _show_page(page: int) -> void:
	_page = page
	_seconds = 0.0
	var all := pages(line)
	var is_last := page == all.size() - 1
	if is_last and line not in _heard:
		_heard.append(line)
	_next.visible = _stays and (_goes_on or not is_last)
	_words.text = all[page]
	_words.visible_characters = 0
	_face.start(recording(line, page), MOODS.get(line, "calm"))
	_voice.stop()
	_voice.stream = load(VOICE % recording(line, page))
	_has_spoken = false


## As much as the longest page needs, so that her face stays where it is from page to page.
func _room_for(which: String) -> Vector2:
	var room := Vector2(FACE.x - 2 * MARGIN, WORDS_HEIGHT)
	if not _stays:
		return room
	for width: float in TEACHING_WIDTHS:
		room.x = width - 2 * MARGIN
		room.y = WORDS_HEIGHT
		for page in pages(which):
			room.y = maxf(room.y, _height_of(page, room.x))
		if room.y <= TEACHING_HEIGHT:
			break
	return room


func _height_of(page: String, width: float) -> float:
	var font := _words.get_theme_font("font")
	var font_size := _words.get_theme_font_size("font_size")
	var needed := font.get_multiline_string_size(
		page, HORIZONTAL_ALIGNMENT_CENTER, width, font_size
	)
	var rows := roundi(needed.y / font.get_height(font_size))
	return needed.y + rows * _words.get_theme_constant("line_spacing")


func leave() -> void:
	line = ""
	_voice.stop()
	hide()


func _gui_input(event: InputEvent) -> void:
	# Leaving on the way down would let the rest of the tap through to the map.
	if event is InputEventMouseButton and not event.pressed:
		_dismiss(true)


func _dismiss(tapped: bool) -> void:
	if tapped and _stays and turn_page():
		return
	var said := line
	leave()
	dismissed.emit(said, tapped)


func _process(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	if not _has_spoken and _seconds >= FIRST_WORD:
		_has_spoken = true
		if SaveFile.is_voice_on():
			_voice.play()
	var length := Hologram.seconds_of(recording(line, _page))
	if not _stays and _seconds > FIRST_WORD + length + LAST_LOOK:
		_dismiss(false)
		return
	# What she says now only comes out of the speaker a moment later.
	_face.show_at(_seconds - FIRST_WORD - AudioServer.get_output_latency(), delta)
	var pace := READING if _stays else 1.0
	var part := clampf((_seconds - FIRST_WORD) * pace / length, 0.0, 1.0)
	_words.visible_characters = ceili(part * _words.text.length())
