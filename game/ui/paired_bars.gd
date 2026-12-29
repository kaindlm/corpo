class_name PairedBars
extends HBoxContainer
## Compares the player with the rival. The icon explains what is compared.


## "most" is what a full bar stands for. 0 means the larger of the two.
func _init(about: Fact, mine: int, theirs: int, show: Callable, most := 0) -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(about)
	var column := Look.column(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var full := most if most else maxi(1, maxi(mine, theirs))
	for side: Array in [[mine, Look.me], [theirs, Look.them]]:
		var row := Look.row(16)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = full
		bar.step = 0
		bar.value = maxi(side[0], 0)
		bar.custom_minimum_size.y = 14
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", _flat(Look.track))
		bar.add_theme_stylebox_override("fill", _flat(side[1]))
		row.add_child(bar)
		var figure := Look.label(show.call(side[0]), Look.BODY, side[1], Look.TEXT_BOLD)
		figure.custom_minimum_size.x = 84
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(figure)
		column.add_child(row)


## The comparisons that the rival screen and the ending share.
static func all(state: GameState, full: bool) -> Array[PairedBars]:
	var me := state.player()
	var them := state.rival()
	var made: Array[PairedBars] = []
	var last := "The higher value wins if nobody has won by Q%d." % Rules.LAST_TURN
	made.append(
		PairedBars.new(
			Fact.new("value", "", "Company value", last),
			Economy.corp_value(state, me),
			Economy.corp_value(state, them),
			Look.money
		)
	)
	made.append(
		PairedBars.new(
			Fact.new("coin", "", "Income", "What each corp earns a quarter."),
			Economy.corp_income(state, me),
			Economy.corp_income(state, them),
			Look.money
		)
	)
	if full:
		var cash := Fact.new("cash", "", "Cash", "What each corp can spend now.")
		made.append(PairedBars.new(cash, me.cash, them.cash, Look.money))
	made.append(
		PairedBars.new(
			Fact.new("land", "", "Districts", "Own %d to win." % Rules.DISTRICTS_TO_WIN),
			state.owned_by(me).size(),
			state.owned_by(them).size(),
			str,
			Rules.DISTRICTS_TO_WIN
		)
	)
	if full:
		var people := Fact.new("people", "", "Population", "People in each corp's districts.")
		made.append(
			PairedBars.new(
				people,
				_people(state, me),
				_people(state, them),
				func(n: int) -> String: return "%dk" % n
			)
		)
		var stock := Fact.new("materials", "", "Materials", "What each corp has to build with.")
		made.append(PairedBars.new(stock, me.materials, them.materials, str))
		var projects := "Projects each corp has finished, out of %d." % Rules.TECHS.size()
		var about := Fact.new("science", "", "Finished research", projects)
		made.append(
			PairedBars.new(about, me.techs.size(), them.techs.size(), str, Rules.TECHS.size())
		)
	return made


static func _people(state: GameState, corp: Corp) -> int:
	return Hud.people_words(state, corp).to_int()


static func _flat(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style
