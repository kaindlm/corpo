class_name ElectionSheet
extends RefCounted
## Fills a full screen with the next election and how much influence the player puts into it.

const CHOICES := {0: "Spend nothing", 50: "Spend half", 100: "Spend it all"}


static func fill(sheet: Sheet, state: GameState, act: Callable) -> void:
	var due := Elections.next_turn(state.turn)
	if due == 0:
		sheet.heading("Election")
		sheet.facts([_city_hall(state)])
		return
	var player := state.player()
	var stock := "Media districts make more of it."
	sheet.heading(
		"Election",
		[
			Fact.new(
				"calendar", "Q%d" % due, "Next election", "Residents vote when Q%d ends." % due
			),
			Fact.new("influence", str(player.influence), "Influence", stock)
		]
	)
	sheet.split()
	_poll(sheet, state)
	var facts: Array[Fact] = [_city_hall(state)]
	if Elections.can_rule(state, player):
		var won := "%d/%d" % [state.landslides[GameState.PLAYER], Rules.ELECTION_TURNS.size()]
		var note := "Get %d%% in every election and you win the game." % Rules.LANDSLIDE_VOTES
		facts.append(Fact.new("trophy", won, "Landslides", note))
	if state.vote_shift:
		var won_war := state.vote_shift > 0
		var shift := "%s won the war for votes." % ("You" if won_war else state.rival().title())
		var figure := Look.percent(state.vote_shift / 100.0)
		facts.append(Fact.new("swords", figure, "War", shift))
	sheet.facts(facts)
	sheet.next_column()
	var choices := Look.column(8)
	for percent: int in CHOICES:
		choices.add_child(_choice(state, percent, act))
	sheet.add(choices)


static func _city_hall(state: GameState) -> Fact:
	var note := (
		"Whoever wins earns %d%% more until the next election."
		% roundi(Rules.CITY_HALL_INCOME * 100)
	)
	if state.city_hall == District.NOBODY:
		return Fact.new("hall", "Nobody", "City hall", note)
	var who := state.corps[state.city_hall].title()
	return Fact.new("hall", who, "City hall", note, Look.owner_color(state.city_hall))


## How the residents would vote today, with the undecided in the middle.
static func _poll(sheet: Sheet, state: GameState) -> void:
	var votes := Elections.poll(state)
	var mine: float = votes[GameState.PLAYER] / 100.0
	var theirs: float = votes[GameState.RIVAL] / 100.0
	sheet.add(
		CellBar.new(50, 24).show_parts(
			[
				[0.0, mine, Look.me],
				[mine, 1.0 - theirs, Look.quiet],
				[1.0 - theirs, 1.01, Look.them]
			]
		)
	)
	var calm := "Residents of %s districts below %d anger vote for %s."
	var row := Look.row(0)
	row.add_child(
		Fact.new(
			"ballot",
			_percent(votes[GameState.PLAYER]),
			"Your votes",
			calm % ["your", Rules.PROTEST, "you"],
			Look.me
		)
	)
	row.add_child(Look.space())
	var undecided := (
		"Residents of independent and protesting districts. They follow whoever spends more "
		+ "influence, in proportion."
	)
	row.add_child(Fact.new("people", _percent(votes.undecided), "Undecided", undecided, Look.CALM))
	row.add_child(Look.space())
	row.add_child(
		Fact.new(
			"ballot",
			_percent(votes[GameState.RIVAL]),
			"%s's votes" % state.rival().title(),
			calm % ["their", Rules.PROTEST, "them"],
			Look.them
		)
	)
	sheet.add(row)


static func _choice(state: GameState, percent: int, act: Callable) -> ActionRow:
	var player := state.player()
	var chosen := player.pledge == percent
	var move := Elections.pledge.bind(state, player, percent)
	var row := ActionRow.new(CHOICES[percent], act.bind(move, false), false, chosen)
	row.custom_minimum_size.y = Look.TOUCH
	var ink := Look.ON_ACCENT if chosen else Look.text
	var edge := Control.new()
	edge.custom_minimum_size.x = 20
	row.content.add_child(edge)
	row.content.add_child(Look.paragraph(row.title, Look.BODY, ink, Look.DISPLAY))
	var amount := str(roundi(player.influence * percent / 100.0))
	var note := "What this takes from the influence you have now, on election day."
	row.content.add_child(Fact.new("influence", amount, "Influence", note, ink))
	return row


static func _percent(share: float) -> String:
	return "%d%%" % roundi(share)
