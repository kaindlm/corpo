class_name AlertStrip
extends RefCounted
## Fills the strip with the first alert on the list. The main button moves on to the next one.

## How much of the strip the text of a decision gets, by the number of choices, which get 1.
const TEXT_SHARE := {2: 0.5, 3: 0.4}
const CHOICE_ICON := 30


## "answer" takes the number of the chosen option. "open" shows what the alert is about.
static func fill(strip: Strip, state: GameState, answer: Callable, open: Callable) -> void:
	var alert := state.alerts[0]
	if alert.has("earned"):
		_totals(strip, state, alert)
		return
	var words := _words(alert)
	strip.add(words)
	if alert.has("options"):
		words.size_flags_stretch_ratio = TEXT_SHARE[alert.options.size()]
		_choices(strip, state, alert, answer)
		return
	var facts: Array = _facts(alert)
	if alert.has("tech"):
		facts.append(CorpSheets.tech_fact(alert.tech))
	for fact: Fact in facts:
		fact.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		strip.add(fact)
	strip.add(Look.gap(10))
	if alert.has("goto"):
		var place: String = str(alert.goto)
		if alert.goto is int:
			place = state.districts[alert.goto].title()
		var button := Look.button("Open " + place, open)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size.x = button.get_child(0).get_combined_minimum_size().x + 40
		strip.add(Strip.padded(button))


static func _words(alert: Dictionary) -> Control:
	var column := Look.column(4)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Look.paragraph(alert.title, Look.BODY, Look.text, Look.DISPLAY_BOLD)
	title.add_theme_constant_override("line_spacing", -4)
	column.add_child(title)
	if alert.text:
		column.add_child(Look.paragraph(alert.text))
	var made := Strip.padded(column, Strip.PADDING, 8)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


static func _facts(alert: Dictionary) -> Array:
	return alert.get("facts", []).map(func(parts: Array) -> Fact: return Fact.from_list(parts))


## What each district made shows on the map, so only the totals are left for the strip.
static func _totals(strip: Strip, state: GameState, alert: Dictionary) -> void:
	strip.slim()
	var mine: Dictionary = alert.earned.districts
	var total: int = mine.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	strip.add(Look.gap(Strip.PADDING))
	for side: Array in [
		[state.player().title(), total, Look.me],
		[state.rival().title(), alert.earned.rival, Look.them]
	]:
		# The first word of a corp's name is enough here.
		var corp: String = side[0]
		var name_label := Look.label(_short(corp), Look.SMALL, side[2], Look.DISPLAY)
		strip.add(name_label)
		strip.add(Look.gap(8))
		strip.add(Look.label(Look.money(side[1]), Look.TITLE, side[2], Look.DISPLAY_BOLD))
		strip.add(Look.gap(20))
	strip.add(Look.space())
	for fact: Fact in _facts(alert):
		strip.add(fact)
	strip.add(Look.gap(6))


## "Ninth Bridge Robotics" without its last word.
static func _short(corp: String) -> String:
	return corp.substr(0, corp.rfind(" ")) if " " in corp else corp


static func _choices(strip: Strip, state: GameState, alert: Dictionary, answer: Callable) -> void:
	strip.is_wide = true
	var district := state.districts[alert.goto]
	var choices := Look.row(8)
	for i in alert.options.size():
		var option: Dictionary = alert.options[i]
		var can := Events.can_choose(state, alert, i)
		var row := ActionRow.new(option.label, answer.bind(i), not can, false, true)
		row.add_name()
		var line := HFlowContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("h_separation", 0)
		line.add_theme_constant_override("v_separation", 0)
		line.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		for fact in _option_facts(state, district, option, can):
			fact.custom_minimum_size.x = 0
			line.add_child(fact.resize(CHOICE_ICON, Look.SMALL).flush())
		row.content.add_child(line)
		choices.add_child(row)
	var room := Strip.padded(choices, 8, 8)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add(room)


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
	var everywhere: int = option.get("anger_all", 0)
	# If all districts change alike, one figure for all of them says enough.
	if here and not option.get("sell", false):
		facts.append(_outcome(district, here + everywhere))
	if everywhere:
		facts.append(_anger_fact(everywhere, "Added in every district you own."))
	var theirs: int = option.get("rival_anger", 0)
	if theirs:
		var fact := _anger_fact(theirs, "Added in every %s district." % state.rival().title())
		Look.color_button(fact, Look.them)
		facts.append(fact)
	if option.get("level", 0):
		var note := "%s goes up a level, so it earns more." % district.title()
		facts.append(Fact.new("level", Look.change(option.level), "Level", note))
	if option.get("sell", false):
		var note := "%s goes to %s." % [district.title(), state.rival().title()]
		facts.append(Fact.new("land", "−1", "District", note, Look.WARNING))
	return facts


static func _anger_fact(amount: int, note: String) -> Fact:
	var color := Look.WARNING if amount > 0 else Look.text
	var what := note if amount > 0 else note.replace("Added", "Taken off")
	return Fact.new("anger", Look.change(amount) + " all", "Anger", what, color)


## Anger in the district now, and where a choice leaves it.
static func _outcome(district: District, change: int) -> Fact:
	var after := clampi(district.anger + change, 0, Rules.REVOLT)
	var figure := str(after)
	if after != district.anger:
		figure = "%d → %d" % [district.anger, after]
	var note := "Anger in %s now, and after this choice." % district.title()
	return Fact.new("anger", figure, "Anger", note, Strip.loud(after))
