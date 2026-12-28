class_name AlertSheet
extends RefCounted
## Fills a sheet with the first alert on the list. The main button moves on to the next one.

const OUTCOME_CELLS := 30


## "answer" takes the number of the chosen option. "open" shows what the alert is about.
static func fill(sheet: Sheet, state: GameState, answer: Callable, open: Callable) -> void:
	var alert := state.alerts[0]
	if alert.has("earned"):
		_results(sheet, state, alert)
		return
	if alert.has("options"):
		_decision(sheet, state, alert, answer)
		return
	sheet.heading(alert.title, [], false)
	sheet.text(alert.text)
	var facts: Array = alert.get("facts", []).map(
		func(parts: Array) -> Fact: return Fact.from_list(parts)
	)
	if alert.has("tech"):
		facts.append(CorpSheets.tech_fact(alert.tech))
	if facts:
		sheet.facts(facts)
	if alert.has("goto"):
		var place: String = str(alert.goto)
		if alert.goto is int:
			place = state.districts[alert.goto].title()
		sheet.add(Look.button("Open " + place, open))


static func _results(sheet: Sheet, state: GameState, alert: Dictionary) -> void:
	sheet.heading(alert.title, [], false)
	var mine: Dictionary = alert.earned.districts
	var total: int = mine.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	sheet.split()
	var totals := Look.row(0)
	totals.add_child(_total(state.player().title(), total, Look.me))
	totals.add_child(_total(state.rival().title(), alert.earned.rival, Look.them))
	sheet.add(totals)
	sheet.facts(alert.facts.map(func(parts: Array) -> Fact: return Fact.from_list(parts)))
	sheet.next_column()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(Look.space())
	var levels := "People protest at %d, strike at %d and throw you out at %d."
	var headings: Array[Array] = [
		["coin", "Earned", "What each district paid you last quarter."],
		["anger", "Anger", levels % [Rules.PROTEST, Rules.STRIKE, Rules.REVOLT]],
		["trend", "Change in anger", "How much anger moves each quarter at the current service."],
	]
	for heading in headings:
		var fact := Fact.new(heading[0], "", heading[1], heading[2], Look.quiet)
		fact.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(fact)
	for index: int in mine:
		var district := state.districts[index]
		var kept := district.owner == GameState.PLAYER
		var name_label := Look.paragraph(district.title())
		name_label.custom_minimum_size.y = 56
		grid.add_child(name_label)
		grid.add_child(_cell(Look.money(mine[index]), Look.text))
		var mood := Look.anger_color(district.anger)
		if district.anger < Rules.PROTEST or not kept:
			mood = Look.text
		grid.add_child(_cell(str(district.anger) if kept else "–", mood))
		var change := Look.change(Economy.anger_change(state, district))
		grid.add_child(_cell(change if kept else "–", Look.text))
	sheet.add(grid)


static func _total(corp: String, amount: int, color: Color) -> Control:
	var column := Look.column(-10)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(Look.label(corp, Look.SMALL, color, Look.DISPLAY))
	column.add_child(Look.label(Look.money(amount), Look.FIGURE, color, Look.DISPLAY_BOLD))
	return column


static func _cell(words: String, color: Color) -> Label:
	var made := Look.label(words, Look.BODY, color)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return made


static func _decision(sheet: Sheet, state: GameState, alert: Dictionary, answer: Callable) -> void:
	var district := state.districts[alert.goto]
	var now := "Anger in %s now." % district.title()
	var color := Look.anger_color(district.anger)
	sheet.heading(alert.title, [Fact.new("anger", str(district.anger), "Anger", now, color)], false)
	sheet.text(alert.text)
	for i in alert.options.size():
		var option: Dictionary = alert.options[i]
		var can := Events.can_choose(state, alert, i)
		var row := ActionRow.new(option.label, answer.bind(i), not can, false, true)
		row.add_name()
		var facts := _option_facts(state, district, option, can)
		var line := Look.row(4)
		for fact in facts:
			line.add_child(fact)
		if not option.get("sell", false):
			line.add_child(_outcome(district, option))
		row.content.add_child(line)
		sheet.add(row)


static func _option_facts(
	state: GameState, district: District, option: Dictionary, can: bool
) -> Array[Fact]:
	var facts: Array[Fact] = []
	var cash: int = option.get("cash", 0)
	if cash:
		var note := "You get this now." if cash > 0 else "You pay this now."
		if not can:
			note = "You only have %s." % Look.money(state.player().cash)
		facts.append(Fact.new("coin", Look.money_change(cash), "Cash", note, Look.me))
	var here: int = option.get("anger", 0)
	if here:
		facts.append(_anger_fact(here, "", "Added in %s." % district.title()))
	var everywhere: int = option.get("anger_all", 0)
	if everywhere:
		facts.append(_anger_fact(everywhere, " all", "Added in every district you own."))
	var theirs: int = option.get("rival_anger", 0)
	if theirs:
		var fact := _anger_fact(
			theirs, " all", "Added in every %s district." % state.rival().title()
		)
		Look.color_button(fact, Look.them)
		facts.append(fact)
	if option.get("level", 0):
		var note := "%s goes up a level, so it earns more." % district.title()
		facts.append(Fact.new("level", Look.change(option.level), "Level", note))
	if option.get("sell", false):
		var note := "%s goes to %s." % [district.title(), state.rival().title()]
		facts.append(Fact.new("land", "−1", "District", note, Look.WARNING))
	return facts


static func _anger_fact(amount: int, reach: String, note: String) -> Fact:
	var color := Look.WARNING if amount > 0 else Look.text
	var what := note if amount > 0 else note.replace("Added", "Taken off")
	return Fact.new("anger", Look.change(amount) + reach, "Anger", what, color)


## Where a choice leaves anger in the district.
static func _outcome(district: District, option: Dictionary) -> Control:
	var change: int = option.get("anger", 0) + option.get("anger_all", 0)
	var after := clampi(district.anger + change, 0, Rules.REVOLT)
	var row := Look.row(16)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var color := Look.anger_color(after)
	row.add_child(
		CellBar.new(OUTCOME_CELLS).show_parts([[0.0, float(after) / Rules.REVOLT, color]])
	)
	var figure := Look.label(str(after), Look.BODY, color, Look.TEXT_BOLD)
	figure.custom_minimum_size.x = 44
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(figure)
	return row
