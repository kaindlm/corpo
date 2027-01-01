class_name FullScreen
extends MarginContainer
## The start and end screens. They sit at the bottom of the screen, over the city.

const WIDEST := 1240.0
const TITLE_SIZE := 112

var _picked := "lagoon"
var _can_resume := false
var _start: Callable
var _resume: Callable
var _column := Look.column(20)


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(Look.BASE, 0.0))
	gradient.set_color(1, Color(Look.BASE, 0.96))
	gradient.set_offset(0, 0.0)
	gradient.set_offset(1, 0.5)
	var picture := GradientTexture2D.new()
	picture.gradient = gradient
	picture.fill_to = Vector2(0, 1)
	shade.texture = picture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var inner := MarginContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		inner.add_theme_constant_override("margin_" + side, Look.EDGE)
	inner.add_theme_constant_override("margin_bottom", 28)
	add_child(inner)
	_column.size_flags_vertical = Control.SIZE_SHRINK_END
	inner.add_child(_column)


## Keeps clear of the notch and the system bar.
func fit_screen(safe: Rect2, screen: Vector2) -> void:
	var inner: MarginContainer = get_child(1)
	var side := maxf(safe.position.x + Look.EDGE, (screen.x - WIDEST) / 2)
	inner.add_theme_constant_override("margin_left", int(side))
	inner.add_theme_constant_override("margin_right", int(side))
	inner.add_theme_constant_override("margin_bottom", int(maxf(screen.y - safe.end.y, 28)))


## "start" takes the id of the corp to play. "resume" is only offered if there is a saved game.
func show_start(can_resume: bool, start: Callable, resume: Callable) -> void:
	_can_resume = can_resume
	_start = start
	_resume = resume
	_fill_start()


func show_end(state: GameState, again: Callable) -> void:
	var words := "You won" if state.result.won else "You lost"
	var both := Look.row(48)
	var left := Look.column(20)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_END
	left.add_child(Look.label(words.to_upper(), TITLE_SIZE, Look.me, Look.DISPLAY_BOLD))
	left.add_child(Look.paragraph(state.result.reason, 34))
	left.add_child(Look.button("Play again", again, true))
	both.add_child(left)
	var bars := Look.column(0)
	for pair in PairedBars.all(state, false):
		bars.add_child(pair)
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.size_flags_vertical = Control.SIZE_SHRINK_END
	both.add_child(bars)
	_column.add_child(both)


func _fill_start() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	Look.use_corp(_picked)
	theme = Look.theme()
	_column.add_child(Look.label("CORPO", TITLE_SIZE, Look.me, Look.DISPLAY_BOLD))
	var cards := Look.row(20)
	for id: String in Rules.CORPS:
		cards.add_child(_card(id))
	_column.add_child(cards)
	var row := Look.row(20)
	var start := Look.button(
		"New game" if _can_resume else "Start",
		func() -> void: _start.call(_picked),
		not _can_resume
	)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(start)
	if _can_resume:
		var resume := Look.button("Continue", _resume, true)
		resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(resume)
	_column.add_child(row)


func _card(id: String) -> ActionRow:
	var corp: Dictionary = Rules.CORPS[id]
	var color: Color = Look.CORP_COLORS[id]
	var chosen := id == _picked
	var row := ActionRow.new(corp.name, _pick.bind(id), false, false, true)
	var frame := Frame.new(color if chosen else Look.tint(color, 0.35))
	frame.fill = Color(Look.tint(color, 0.2 if chosen else 0.04), 0.95)
	frame.cut = 30
	for state: String in ["normal", "hover", "pressed"]:
		row.button.add_theme_stylebox_override(state, frame)
	var title: String = corp.name.to_upper()
	row.content.add_child(Look.paragraph(title, 36, color, Look.DISPLAY_BOLD))
	var facts := Look.row(0)
	facts.add_child(Fact.new("pin", corp.home, "Home", "Where the corp comes from."))
	for industry: String in corp.start:
		var name_of_it: String = Rules.INDUSTRIES[industry].name
		facts.add_child(
			Fact.new(industry, "", name_of_it, "You start with one of these districts.")
		)
	facts.add_child(Look.space())
	facts.add_child(_price_fact("flowers", corp.campaign_price, corp))
	facts.add_child(_price_fact("up", corp.upgrade_price, corp))
	row.content.add_child(facts)
	return row


func _price_fact(icon_name: String, price: float, corp: Dictionary) -> Fact:
	var cheaper := price < 1
	return Fact.new(
		icon_name,
		Look.percent(price - 1),
		"Strength" if cheaper else "Weakness",
		corp.strength if cheaper else corp.weakness,
		Look.GOOD if cheaper else Look.WARNING
	)


func _pick(id: String) -> void:
	_picked = id
	_fill_start()
