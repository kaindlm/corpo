class_name FullScreen
extends PanelContainer
## The start and end screens.

const WIDEST := 640.0

var _column := VBoxContainer.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", Look.box(Color(Look.SURFACE, 0.84), 0, 0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(center)
	_column.custom_minimum_size.x = WIDEST
	_column.add_theme_constant_override("separation", 20)
	center.add_child(_column)


## "start" takes the id of the corp to play. "resume" is only offered if there is a saved game.
func show_start(can_resume: bool, start: Callable, resume: Callable) -> void:
	_column.add_child(Look.label("Corpo", 72, Look.TEXT, true))
	if can_resume:
		_column.add_child(Look.primary(Look.button("Continue your game", resume)))
	_column.add_child(Look.label("Pick your corp. The other one is your rival.", Look.BODY))
	for id: String in Rules.CORPS:
		var corp: Dictionary = Rules.CORPS[id]
		var kinds: Array = corp.start.map(
			func(kind: String) -> String: return Rules.INDUSTRIES[kind].name.to_lower()
		)
		var detail := (
			"From %s. Starts with %s and %s.\n%s\n%s"
			% [corp.home, kinds[0], kinds[1], corp.strength, corp.weakness]
		)
		var choice := Look.choice(corp.name, "", detail, start.bind(id))
		for state: String in ["normal", "hover", "pressed"]:
			var style := Look.box(Look.PRESSED if state == "pressed" else Look.RAISED)
			style.border_width_left = 8
			style.border_color = DistrictView.CORP_COLORS[id]
			choice.add_theme_stylebox_override(state, style)
		choice.get_child(0).offset_left = 28
		_column.add_child(choice)


func show_end(state: GameState, again: Callable) -> void:
	_column.add_child(
		Look.label("You won" if state.result.won else "You lost", 72, Look.TEXT, true)
	)
	_column.add_child(Look.paragraph(state.result.reason))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", 10)
	var rows := [["Q%d" % state.turn, "You", "Rival"], ["Value"], ["Income"], ["Districts"]]
	for corp in state.corps:
		rows[1].append(Look.money(Economy.corp_value(state, corp)))
		rows[2].append(Look.money(Economy.corp_income(state, corp)))
		rows[3].append(str(state.owned_by(corp).size()))
	for row: Array in rows:
		for i in 3:
			var cell := Look.label(row[i], Look.BODY, Look.QUIET if i == 0 else Look.TEXT)
			if i == 0:
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(cell)
	_column.add_child(grid)
	_column.add_child(Look.primary(Look.button("Play again", again)))
