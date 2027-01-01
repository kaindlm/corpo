class_name Recap
extends RefCounted
## Writes what happened last quarter, as lines with a "part", an "icon", a "name", a "result" and a
## "tone" ("good", "bad" or nothing). "goto" says what a line is about: the index of a district,
## "research", "mercs", "election" or "rival".

enum { DONE, WAR, RIVAL, CITY, WORK }


static func line(
	part: int, icon: String, name: String, result: String, goto: Variant = null, tone := ""
) -> Dictionary:
	var made := {"part": part, "icon": icon, "name": name, "result": result, "tone": tone}
	if goto != null:
		made.goto = goto
	return made


## Finished work. What the rival finished goes with its other news.
static func done(
	owner: int, icon: String, name: String, result: String, goto: Variant
) -> Dictionary:
	if owner == GameState.PLAYER:
		return line(DONE, icon, name, result, goto, "good")
	return line(RIVAL, icon, name, result, goto if goto is int else "rival")


## What each district made, by index, and the rival in all. The lines follow later.
static func write(state: GameState, lines: Array[Dictionary], incomes: Array) -> Dictionary:
	var mine := {}
	var theirs := 0
	for district in state.districts:
		if district.owner == GameState.PLAYER:
			mine[district.index] = incomes[district.index]
		elif district.owner == GameState.RIVAL:
			theirs += incomes[district.index]
	return {
		"title": "",
		"text": "",
		"recap": in_order(lines),
		"earned": {"districts": mine, "rival": theirs},
	}


static func in_order(lines: Array[Dictionary]) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = []
	for part: int in [DONE, WAR, RIVAL, CITY]:
		sorted.append_array(lines.filter(func(l: Dictionary) -> bool: return l.part == part))
	return sorted


## What came in besides money, and any power shortage.
static func totals(state: GameState) -> Array:
	var made := Economy.production(state, state.player())
	var facts := [
		["science", "+%d" % made.science, "Science", "What came in last quarter."],
		["materials", "+%d" % made.materials, "Materials", "What came in last quarter."],
		["influence", "+%d" % made.influence, "Influence", "What came in last quarter."],
	]
	var power := Economy.power_share(state, state.player())
	if power < 1.0:
		var cut := roundi((1.0 - power) * 100)
		var note := "You are short of power, which cuts your income by this much."
		facts.append(["bolt", "−%d%%" % cut, "Power shortage", note])
	return facts


## News is what War.fight returned.
static func war_news(state: GameState, news: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if news.is_empty():
		return lines
	if news.has("winner"):
		lines.append(_war_over(state, news))
	else:
		var gained: int = news.gained
		var score := "%+d this quarter, now %+d" % [gained, War.player_score(state)]
		var tone := "good" if gained > 0 else "bad"
		lines.append(line(WAR, "swords", "War score", score, "mercs", tone))
	for corp in state.corps:
		if news.raided[corp.index]:
			var ours := corp.index == GameState.PLAYER
			var name := "Your raid" if ours else "Their raid"
			var result := ("+$%dM" if ours else "−$%dM") % news.raided[corp.index]
			lines.append(line(WAR, "raid", name, result, "mercs", "good" if ours else "bad"))
	return lines


static func _war_over(state: GameState, news: Dictionary) -> Dictionary:
	if news.winner == District.NOBODY:
		return line(WAR, "truce", "War over", "A draw", "mercs")
	var won: bool = news.winner == GameState.PLAYER
	var result := ""
	if news.district >= 0:
		var place := state.districts[news.district].title()
		result = ("%s is yours" if won else "%s is theirs") % place
	elif news.votes:
		result = ("+%d%% of the next vote" if won else "−%d%% of the next vote") % news.votes
	else:
		result = ("+$%dM" if won else "−$%dM") % news.paid
	var goto: Variant = news.district if news.district >= 0 else "mercs"
	return line(
		WAR,
		"trophy" if won else "revolt",
		"War won" if won else "War lost",
		result,
		goto,
		"good" if won else "bad"
	)


static func war_declared(state: GameState) -> Dictionary:
	var wants := "For up to $%dM" % War.reparations(state.player())
	if state.war.aim == "district":
		wants = "For " + state.districts[state.war.target].title()
	elif state.war.aim == "votes":
		wants = "For %d%% of the next vote" % Rules.WAR_VOTES
	return line(WAR, "swords", "They declared war", wants, "mercs", "bad")


static func unpaid_team(corp: Corp) -> Dictionary:
	return line(WAR, "mercs", "Unpaid mercs left", "Level %d" % corp.team_level, "mercs", "bad")


## The election is what Elections.hold returned.
static func election(election: Dictionary) -> Dictionary:
	var won: bool = election.winner == GameState.PLAYER
	var result := "You, with %d%%" % election.votes
	if not won:
		result = "The rival, with %d%%" % (100 - election.votes)
	return line(CITY, "hall", "City hall", result, "election", "good" if won else "bad")


static func election_due(state: GameState) -> Dictionary:
	var votes := roundi(Elections.poll(state)[GameState.PLAYER])
	return line(CITY, "ballot", "Election this quarter", "You have %d%%" % votes, "election")


static func board(state: GameState, met: bool, earned: int, target: int) -> Dictionary:
	var result := "$%dM/$%dM, " % [earned, target]
	if met:
		result += "+$%dM" % Rules.BOARD_BONUS
	else:
		result += "miss %d/%d" % [state.player().strikes, Rules.BOARD_PATIENCE]
	return line(CITY, "target", "Board target", result, null, "good" if met else "bad")


static func revolt(state: GameState, district: District) -> Dictionary:
	var lost := "you" if district.owner == GameState.PLAYER else state.rival().title()
	var tone := "bad" if district.owner == GameState.PLAYER else ""
	return line(CITY, "revolt", district.title(), "Threw %s out" % lost, district.index, tone)


static func income_level(district: District, change: int) -> Dictionary:
	var tone := "good" if change > 0 else "bad"
	var level := district.income_level_name()
	return line(CITY, "wallet", district.title(), "Now " + level.to_lower(), district.index, tone)


static func moved_out(left: int) -> Dictionary:
	var thousands := maxi(roundi(left / 1000.0), 1)
	return line(CITY, "people", "Moved out", "%dk people" % thousands, null, "bad")


static func donation_back(cash: int) -> Dictionary:
	return line(DONE, "bundles", "Our foundation", "+$%dM" % cash, null, "good")


## A new rank, which brings a skill to choose.
static func rank_up(leader: Leader, goto: Variant) -> Dictionary:
	return line(DONE, "leader", leader.name, "Rank %d" % leader.rank(), goto, "good")


## A line for each of the player's districts that crossed into trouble, or is about to revolt.
static func warnings(state: GameState) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for district in state.owned_by(state.player()):
		var change := Economy.anger_change(state, district)
		var before := district.anger - change
		var what := ""
		var icon := "strike"
		if district.anger + change >= Rules.REVOLT:
			what = "Revolts next quarter"
			icon = "revolt"
		elif district.anger >= Rules.STRIKE and before < Rules.STRIKE:
			what = "On strike"
		elif district.anger >= Rules.PROTEST and before < Rules.PROTEST:
			what = "Protesting"
			icon = "protest"
		if what:
			found.append(line(CITY, icon, district.title(), what, district.index, "bad"))
	return found
