class_name CommunitySheet
extends RefCounted
## Fills a full screen with the ways to calm a district. Each is a card that runs when tapped.


static func fill(sheet: Sheet, state: GameState, district: District, act: Callable) -> void:
	var player := state.player()
	var stock := "What you have."
	var next := "%s next quarter." % Look.change(DistrictSheet.next_anger(state, district))
	var mood := Fact.new(Icons.anger(district.anger), str(district.anger), "Anger", next)
	Look.color_button(mood, Icons.anger_tint(district.anger))
	var facts: Array[Fact] = [
		Fact.new(district.industry, district.title(), "District", "Where the program runs."),
		mood,
		Fact.new("cash", Look.money(player.cash), "Cash", stock),
		Fact.new("influence", str(player.influence), "Influence", stock),
		Fact.new("science", str(player.science), "Science", stock),
	]
	sheet.heading("Community relations", facts, Look.me)
	var cards := Look.row(12)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for program: String in Rules.PROGRAMS:
		cards.add_child(_card(state, district, program, act))
	sheet.add(cards)
	var note := _note(district)
	if note:
		sheet.add(Look.paragraph(note, Look.BODY))


## Opens the programs from the strip or the details.
static func row(open: Callable) -> ActionRow:
	var about := "Programs that help residents feel better about us. One can start each quarter."
	return ActionRow.listed(Fact.new("flowers", "", "Community", about), open, [], "")


static func _note(district: District) -> String:
	if district.campaigned:
		return "A program has started here this quarter. The next one can start next quarter."
	if district.anger == 0:
		return "Nobody in %s is angry." % district.title()
	return ""


static func _card(
	state: GameState, district: District, program: String, act: Callable
) -> ActionRow:
	var player := state.player()
	var rule: Dictionary = Rules.PROGRAMS[program]
	var can := Relations.can_run(player, district, program)
	var move := Relations.run.bind(state, player, district, program)
	var card := ActionRow.new(rule.name, act.bind(move, false), not can, false, true)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.content.add_theme_constant_override("separation", 10)
	var ink := Look.me if can else Look.quiet
	var icon := Look.picture(rule.icon, ink, 52)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.content.add_child(icon)
	var words := Look.text if can else Look.quiet
	card.content.add_child(Look.paragraph(rule.name, Look.BODY, words, Look.DISPLAY_BOLD))
	card.content.add_child(Look.paragraph(rule.about, Look.SMALL, words))
	var filler := Look.space()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.content.add_child(filler)
	var gains := HFlowContainer.new()
	gains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gains.add_theme_constant_override("h_separation", 0)
	for fact in _gains(state, district, program, words):
		gains.add_child(fact)
	_line_up(gains)
	card.content.add_child(gains)
	var costs := Look.row(0)
	var price := Look.money(Relations.cost(player, district, program))
	costs.add_child(Fact.new("cash", price, "Cash", "What it costs.", words))
	var resource: String = rule.resource
	var units := str(Relations.units(district, program))
	var used := "What it uses up."
	costs.add_child(Fact.new(resource, units, resource.capitalize(), used, words))
	_line_up(costs)
	card.content.add_child(costs)
	card.refuse(Refusals.calm(player, district, program))
	return card


## What a program does, as figures.
static func _gains(
	state: GameState, district: District, program: String, ink: Color
) -> Array[Fact]:
	var player := state.player()
	var calm := Look.change(-Relations.calm(player, district, program))
	var made: Array[Fact] = [Fact.new("anger", calm, "Anger", "Taken off now.", ink)]
	match program:
		"donation":
			var back := "+%s" % Look.money(Relations.money_back(player, district, program))
			made.append(Fact.new("coin", back, "Returned", "Back with us next quarter.", ink))
		"wellness":
			var later := (
				"Taken off in each of the next %d quarters." % Rules.PROGRAMS.wellness.quarters
			)
			made.append(Fact.new("time", _wellness(), "Anger", later, ink))
		"relocation":
			var risk := "%d%%" % roundi(Relations.risk(state, district) * 100)
			var about := (
				"The chance that somebody films the van. That adds %d anger here and %d in your "
				+ "other districts. Security in the district lowers it."
			)
			about = about % [Rules.BACKFIRE_ANGER, Rules.BACKFIRE_ELSEWHERE]
			made.append(Fact.new("dice", risk, "Exposure", about, ink))
	return made


static func _wellness() -> String:
	return "%d× %s" % [Rules.PROGRAMS.wellness.quarters, Look.change(-Rules.WELLNESS_CALM)]


## Starts the first figure of a row where the words above it start.
static func _line_up(facts: Container) -> void:
	facts.get_child(0).get_theme_stylebox("normal").content_margin_left = 0
