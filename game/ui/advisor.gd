class_name Advisor
extends PanelContainer
## A hologram above the turn button. It says in a few words what the player is short of, then
## leaves, or stays to show a step of the walkthrough. art/advisor/speak.py makes her voice.

## When it goes by itself or at a tap, but not when "leave" sends it away.
signal dismissed(line: String, tapped: bool)

const GROUP := "advisor"
const VOICE := "res://assets/advisor/voice/%s.ogg"
## The same words are in art/advisor/lines.json, which she speaks.
const LINES := {
	"cash": "We can’t afford that.",
	"materials": "We need more materials.",
	"science": "We need more science.",
	"influence": "We need more influence.",
	"schemed": "One scheme per quarter. Legal insists.",
	"truce": "We signed a truce.",
	"no_team": "We have no mercs.",
	"no_strike": "They have to be on strike first.",
	"grudge": "They still won’t deal with us.",
	"lab_busy": "The lab is busy.",
	"power": "We need more power.",
	"lab_idle": "The lab has nothing to do.",
	"goal": "Own seven districts and we win.",
	"target": "Miss three board targets and we’re fired.",
	"own": "This one is ours. Open it.",
	"anger": "The flame is their anger. Watch it.",
	"price": "The more we charge, the angrier they get.",
	"pick": "Pick a price. We can always change it.",
	"for_sale": "The dashed ones are for sale. Open one.",
	"buy": "If we can pay for it, it’s ours.",
	"figures": "Tap any figure to see what it means.",
	"lab": "Give the lab a project.",
	"end": "That’s all for this quarter. End it.",
	"war": "We’re at war. Give the mercs a plan.",
	"protest": "They’re protesting. We could apologize.",
	"upgrade": "We can afford an upgrade.",
	"recap": "Here’s what happened last quarter.",
	"wait": "It takes a few quarters to finish.",
	"branch": "The first upgrade sets its path for good.",
	"level": "Each new level opens another service.",
	"leader": "This leader is ready for a new skill.",
	"captain": "Our captain is ready for a new skill.",
	"rival": "See what the other side is up to.",
	"mercs": "Hire mercs here, before a war.",
	"election": "An election is next. Buy some votes.",
}
const SHORTAGES: Array[String] = ["cash", "materials", "science", "influence", "power"]
const TINTS := {"lagoon": Color(1.0, 0.2, 0.5), "bridge": Color(0.1, 0.65, 1.0)}
const FACE := Vector2(278, 226)
const WORDS_HEIGHT := 86.0
const NEXT_HEIGHT := 44.0
const MARGIN := 14
## She appears a little before she speaks.
const FIRST_WORD := 0.25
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
	rows.add_child(_face)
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
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next.custom_minimum_size.y = NEXT_HEIGHT
	_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_next)
	add_child(rows)
	add_child(_voice)
	hide()


func use_corp(corp: String) -> void:
	_corp = corp
	leave()


## Says a line and stays until it is tapped or sent away. "goes_on" means that a tap is the way on.
func teach(which: String, goes_on: bool) -> void:
	say(which)
	_stays = true
	_next.visible = goes_on


func say(which: String) -> void:
	line = which
	_stays = false
	_next.hide()
	_seconds = 0.0
	_words.text = LINES[which]
	_words.add_theme_color_override("font_color", Look.text)
	_next.add_theme_color_override("font_color", Look.me)
	_words.visible_characters = 0
	_face.use_tint(TINTS[_corp])
	_face.start(which, MOODS.get(which, "calm"))
	var frame := Frame.new(Look.WARNING if which in SHORTAGES else Look.me, Color("07060a"), 2)
	frame.cut = 14
	add_theme_stylebox_override("panel", frame)
	_voice.stop()
	_voice.stream = load(VOICE % which)
	_has_spoken = false
	show()


func leave() -> void:
	line = ""
	_voice.stop()
	hide()


func _gui_input(event: InputEvent) -> void:
	# Leaving on the way down would let the rest of the tap through to the map.
	if event is InputEventMouseButton and not event.pressed:
		_dismiss(true)


func _dismiss(tapped: bool) -> void:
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
	var length := Hologram.seconds_of(line)
	if not _stays and _seconds > FIRST_WORD + length + LAST_LOOK:
		_dismiss(false)
		return
	# What she says now only comes out of the speaker a moment later.
	_face.show_at(_seconds - FIRST_WORD - AudioServer.get_output_latency(), delta)
	var part := clampf((_seconds - FIRST_WORD) / length, 0.0, 1.0)
	_words.visible_characters = ceili(part * _words.text.length())
