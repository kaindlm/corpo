class_name Look
extends RefCounted
## Colors, sizes and the shared theme. The screen is 720 units high, which is 360 points on
## Matt's phone, so 2 units are 1 point.
##
## The interface takes the color of the player's corp. Call use_corp before building any of it.

const CORP_COLORS := {"lagoon": Color("ff5c9e"), "bridge": Color("45cbef")}
const BASE := Color("07090c")
const ON_ACCENT := Color("0a0709")
const NOBODY := Color("d3dade")
const CALM := Color("c6ced3")
const GOOD := Color("8fe0b0")
const WARNING := Color("f5b041")
const DANGER := Color("ff6a55")

const SMALL := 24
const BODY := 28
const TITLE := 32
const HEADING := 44
const FIGURE := 60
const STRIP_FIGURE := 40
const TOUCH := 88
const GAP := 14
const MARGIN := 24
const EDGE := 18
const ICON := 38

const TEXT_FONT := preload("res://assets/fonts/ibm_plex_sans_condensed_medium.ttf")
const TEXT_BOLD := preload("res://assets/fonts/ibm_plex_sans_condensed_semibold.ttf")
const DISPLAY := preload("res://assets/fonts/chakra_petch_semibold.ttf")
const DISPLAY_BOLD := preload("res://assets/fonts/chakra_petch_bold.ttf")
const ICONS := "res://assets/icons/%s.svg"
## Icons to use until art/icons/icons.py draws the one with this name.
const STAND_INS := {
	"lock": "level",
	"grid": "bolt",
	"meters": "bill",
	"blackout": "power",
	"robots": "robot",
	"contracts": "gavel",
	"kits": "materials",
	"labs": "science",
	"private": "value",
	"air": "clinic",
	"stacks": "housing",
	"gated": "wall",
	"staff": "people",
	"news": "press",
	"campaigns": "influence",
	"ads": "media",
	"patrols": "guard",
	"barracks": "mercs",
	"agents": "thief",
	"overtime": "calendar",
	"control": "power",
	"selfbuild": "up",
	"profiles": "people",
	"genes": "clinic",
	"bundles": "housing",
	"total": "wallet",
	"combat": "swords",
	"walls": "wall",
	"happy": "trophy",
	"outrage": "molotov",
	"audience": "media",
	"tenants": "robot",
	"infantry": "mercs",
}

static var me: Color
static var them: Color
static var text: Color
static var quiet: Color
## Outlines, bar tracks, and the fills of selected and plain boxes.
static var line: Color
static var track: Color
static var selected: Color
static var fill: Color
static var panel: Color

static var _icons := {}


static func use_corp(id: String) -> void:
	me = CORP_COLORS[id]
	them = CORP_COLORS["bridge" if id == "lagoon" else "lagoon"]
	text = Color.WHITE.lerp(me, 0.1)
	quiet = Color("c9d2d8").lerp(me, 0.28)
	line = tint(me, 0.55)
	track = tint(me, 0.28)
	selected = tint(me, 0.2)
	fill = tint(me, 0.1)
	panel = Color(fill, 0.97)


static func tint(color: Color, amount: float) -> Color:
	return BASE.lerp(color, amount)


static func owner_color(owner: int) -> Color:
	if owner == District.NOBODY:
		return NOBODY
	return me if owner == GameState.PLAYER else them


static func theme() -> Theme:
	var made := Theme.new()
	made.default_font = TEXT_FONT
	made.default_font_size = BODY
	made.set_color("font_color", "Label", text)
	made.set_font("font", "Button", DISPLAY)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		made.set_stylebox(state, "Button", StyleBoxEmpty.new())
	for part: Array in [["scroll", track], ["grabber", line], ["grabber_highlight", line]]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = part[1]
		bar.content_margin_left = 12
		bar.expand_margin_left = -8
		made.set_stylebox(part[0], "VScrollBar", bar)
	made.set_stylebox("grabber_pressed", "VScrollBar", made.get_stylebox("grabber", "VScrollBar"))
	made.set_constant("separation", "VBoxContainer", GAP)
	made.set_constant("separation", "HBoxContainer", GAP)
	return made


static func icon(icon_name: String) -> Texture2D:
	# Kept here, because a texture that nothing holds is gone before it is drawn.
	if not _icons.has(icon_name):
		var path := ICONS % icon_name
		if not ResourceLoader.exists(path):
			path = ICONS % STAND_INS.get(icon_name, icon_name)
		_icons[icon_name] = load(path)
	return _icons[icon_name]


static func picture(icon_name: String, color: Color, side := ICON) -> TextureRect:
	var made := TextureRect.new()
	made.texture = icon(icon_name)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2(side, side)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.modulate = Icons.tint(made.texture, color)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func label(words: String, size := BODY, color := text, font: Font = TEXT_FONT) -> Label:
	var made := Label.new()
	made.text = words
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.add_theme_font_override("font", font)
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func paragraph(words: String, size := BODY, color := text, font: Font = TEXT_FONT) -> Label:
	var made := label(words, size, color, font)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


## A paragraph that breaks between words but never inside one.
static func name_label(words: String, color: Color) -> Label:
	var made := paragraph(words, BODY, color, DISPLAY)
	for word in words.split(" "):
		var width := DISPLAY.get_string_size(word, 0, -1, BODY).x + 2
		made.custom_minimum_size.x = maxf(made.custom_minimum_size.x, width)
	return made


static func column(gap := GAP) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func row(gap := 0) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func space() -> Control:
	var made := Control.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## Empty room of a fixed width in a row.
static func gap(width: float) -> Control:
	var made := Control.new()
	made.custom_minimum_size.x = width
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## A framed button with a word, an icon or both on it. The words are in
## capitals. "filled" is for the one main button of a screen.
static func button(
	words: String, action: Callable, filled := false, icon_name := "", active := false
) -> Button:
	var made := Button.new()
	made.custom_minimum_size.y = TOUCH
	# Lets a drag that starts on a button still scroll the list behind it.
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	var ink := ON_ACCENT if filled else (me if active else text)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var content := row(10)
	if icon_name:
		content.add_child(picture(icon_name, ink, 32 if words else 40))
	var font := DISPLAY_BOLD if filled else DISPLAY
	if words:
		content.add_child(label(words.to_upper(), BODY if filled else SMALL, ink, font))
	middle.add_child(content)
	made.add_child(middle)
	var frame := Frame.new(me if filled or active else line, me if filled else fill)
	if active:
		frame.fill = selected
		frame.mark = me
	var held := frame.copy()
	held.fill = me.darkened(0.2) if filled else track
	for state: String in ["normal", "hover", "disabled"]:
		made.add_theme_stylebox_override(state, frame)
	made.add_theme_stylebox_override("pressed", held)
	made.pressed.connect(action)
	return made


static func color_button(made: Button, ink: Color) -> void:
	var tint := Icons.tint(made.icon, ink)
	for state: String in ["", "_hover", "_pressed", "_focus", "_hover_pressed"]:
		made.add_theme_color_override("font%s_color" % state, ink)
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		made.add_theme_color_override("icon_%s_color" % state, tint)
	made.add_theme_color_override("font_disabled_color", ink)
	made.add_theme_color_override("icon_disabled_color", tint)


static func money(amount: int) -> String:
	if amount == 0:
		return "$0"
	return "−$%dM" % -amount if amount < 0 else "$%dM" % amount


## A change, with its sign.
static func change(amount: int) -> String:
	if amount == 0:
		return "0"
	return ("−%d" if amount < 0 else "+%d") % absi(amount)


static func money_change(amount: int) -> String:
	if amount == 0:
		return "$0"
	return ("−$%dM" if amount < 0 else "+$%dM") % absi(amount)


static func percent(share: float) -> String:
	return change(roundi(share * 100)) + "%"


static func anger_color(anger: int) -> Color:
	if anger >= Rules.STRIKE:
		return DANGER
	return WARNING if anger >= Rules.PROTEST else CALM
