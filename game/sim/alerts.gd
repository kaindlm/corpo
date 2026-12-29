class_name Alerts
extends RefCounted
## Writes the alerts that drive a turn. An alert has a "title" and a "text", which can be empty,
## and may have:
## "tech", a finished project,
## "facts", a list of [icon, figure, name, explanation], shown as icons,
## "earned", what each district and the rival made, which the interface shows as a table,
## "goto", the index of a district or "research",
## "mercs" or "election", for a button that opens it, and
## "options", which makes it a decision. See Events.


static func welcome(state: GameState) -> Dictionary:
	var due := Economy.next_board_turn(1)
	var target: int = Rules.BOARD_TARGETS[due]
	return {
		"title": "Your first quarter",
		"text": "%s has made you regional director of Port Clause." % state.player().title(),
		"facts":
		[
			[
				"target",
				"$%dM by Q%d" % [target, due],
				"Board target",
				(
					"What the board wants you to earn a quarter. Miss %d targets and you are fired."
					% Rules.BOARD_PATIENCE
				)
			],
			[
				"land",
				"%d of %d" % [Rules.DISTRICTS_TO_WIN, Rules.DISTRICTS],
				"Districts to win",
				"Own this many before %s does." % state.rival().title()
			],
		],
	}


static func how_to_squeeze() -> Dictionary:
	return {
		"title": "How to squeeze",
		"text": "Tap a district to choose what it charges.",
		"facts":
		[
			[
				"protest",
				str(Rules.PROTEST),
				"Protest",
				"At this much anger a district earns 25% less."
			],
			["strike", str(Rules.STRIKE), "Strike", "At this much anger a district earns nothing."],
			[
				"revolt",
				str(Rules.REVOLT),
				"Revolt",
				"At this much anger a district throws you out."
			],
		],
		"goto": Rules.PLAYER_START[0],
	}


## "incomes" holds what each district earned for its owner, in the order of the districts.
static func report(state: GameState, incomes: Array) -> Dictionary:
	var mine := {}
	var theirs := 0
	for district in state.districts:
		if district.owner == GameState.PLAYER:
			mine[district.index] = incomes[district.index]
		elif district.owner == GameState.RIVAL:
			theirs += incomes[district.index]
	return {
		"title": "Q%d results" % state.turn,
		"text": "",
		"earned": {"districts": mine, "rival": theirs},
	}


## What the quarter brought besides money: production, people who moved out and any power shortage.
## "left" is how many people moved out of the player's districts.
static func report_facts(state: GameState, left: int) -> Array:
	var made := Economy.production(state, state.player())
	var facts := [
		["science", "+%d" % made.science, "Science", "What came in last quarter."],
		["materials", "+%d" % made.materials, "Materials", "What came in last quarter."],
		["influence", "+%d" % made.influence, "Influence", "What came in last quarter."],
	]
	if left:
		var thousands := maxi(roundi(left / 1000.0), 1)
		facts.append(
			[
				"people",
				"−%dk" % thousands,
				"Moved out",
				"People who left your districts for others."
			]
		)
	var power := Economy.power_share(state, state.player())
	if power < 1.0:
		var cut := roundi((1.0 - power) * 100)
		var note := "You are short of power, which cuts your income by this much."
		facts.append(["bolt", "−%d%%" % cut, "Power shortage", note])
	return facts


static func rival_moves(state: GameState, moves: Array[String]) -> Dictionary:
	return {"title": state.rival().title(), "text": " ".join(moves)}


static func revolt(state: GameState, district: District) -> Dictionary:
	var lost := "you" if district.owner == GameState.PLAYER else state.rival().title()
	var alert := {
		"title": "%s threw %s out" % [district.title(), lost],
		"text": "Residents changed the locks, and the district is independent again.",
		"goto": district.index,
	}
	if district.owner == GameState.PLAYER:
		var until := state.turn + Rules.GRUDGE_TURNS
		alert.facts = [
			["calendar", "Q%d" % until, "Grudge", "They won't deal with you until then."]
		]
	return alert


static func research_done(tech: String) -> Dictionary:
	return {
		"title": "%s is ready" % Rules.TECHS[tech].name,
		"text": "",
		"tech": tech,
		"goto": "research",
	}


static func income_level(district: District, change: int) -> Dictionary:
	var pay := roundi(Rules.INCOME_LEVEL_PAY[district.income_level] * 100)
	var text := "Residents got ahead, and accounting is looking into it."
	if change < 0:
		text = "Residents have sold what they could."
	return {
		"title": "%s is now %s" % [district.title(), district.income_level_name().to_lower()],
		"text": text,
		"facts": [["coin", "%d%%" % pay, "Income", "What people here pay of the normal price."]],
		"goto": district.index,
	}


static func war_declared(state: GameState) -> Dictionary:
	var wants := "up to $%dM" % Rules.REPARATIONS
	if state.war.aim == "district":
		wants = state.districts[state.war.target].title()
	elif state.war.aim == "votes":
		wants = "%d%% of the vote in the next election" % Rules.WAR_VOTES
	return {
		"title": "%s has declared war" % state.rival().title(),
		"text": "It wants %s." % wants,
		"facts":
		[
			["calendar", str(Rules.WAR_TURNS), "Length", "The most quarters a war can last."],
			[
				"anger",
				"+%d" % Rules.WAR_ANGER,
				"Anger",
				"Added every quarter in every district either corp owns, until the war ends."
			],
		],
		"goto": "mercs",
	}


## News is what War.fight returned.
static func war_news(state: GameState, news: Dictionary) -> Dictionary:
	if news.has("winner"):
		return _war_over(state, news)
	var plans: Array[String] = []
	for corp in state.corps:
		var plan: String = Rules.PLAN_NAMES[news.plans[corp.index]]
		plans.append(plan.to_lower() if corp.team_level else "nobody")
	return {
		"title": "War, quarter %d of %d" % [state.war.turns, Rules.WAR_TURNS],
		"text": "You sent %s. They sent %s." % plans,
		"facts":
		[
			[
				"swords",
				"%+d" % War.player_score(state),
				"War score",
				"You win at +%d and lose at −%d." % [Rules.WAR_GOAL, Rules.WAR_GOAL]
			],
		],
		"goto": "mercs",
	}


static func _war_over(state: GameState, news: Dictionary) -> Dictionary:
	if news.winner == District.NOBODY:
		return {"title": "The war ended in a draw", "text": "Both sides have announced a victory."}
	var won: bool = news.winner == GameState.PLAYER
	var alert := {"title": "You won the war" if won else "You lost the war", "text": ""}
	if news.district >= 0:
		var place := state.districts[news.district].title()
		alert.text = "%s is yours now." % place if won else "%s belongs to them now." % place
		alert.goto = news.district
	elif news.votes:
		var side := "yours" if won else "theirs"
		alert.text = "%d%% of the next vote is already %s." % [news.votes, side]
	else:
		var figure := ("+$%dM" if won else "−$%dM") % news.paid
		alert.facts = [["coin", figure, "Reparations", "Paid by the corp that lost."]]
	return alert


static func election_due(state: GameState) -> Dictionary:
	var votes := Elections.poll(state)
	var split := "They follow whoever spends more influence, in proportion."
	return {
		"title": "Election this quarter",
		"text": "Residents vote when the quarter ends.",
		"facts":
		[
			[
				"ballot",
				"%d%%" % roundi(votes[GameState.PLAYER]),
				"Your votes",
				"Residents of your districts below %d anger." % Rules.PROTEST
			],
			["people", "%d%%" % roundi(votes.undecided), "Undecided", split],
			[
				"hall",
				"+%d%%" % roundi(Rules.CITY_HALL_INCOME * 100),
				"City hall",
				"What the winner earns on top until the next election."
			],
		],
		"goto": "election",
	}


## The election is what Elections.hold returned.
static func election_result(state: GameState, election: Dictionary) -> Dictionary:
	var won: bool = election.winner == GameState.PLAYER
	var spent := (
		"What you spent. %s spent %d." % [state.rival().title(), election.spent[GameState.RIVAL]]
	)
	return {
		"title": "%s won city hall" % ("You" if won else state.rival().title()),
		"text": "",
		"facts":
		[
			["ballot", "%d%%" % election.votes, "Your votes", "Your share of the whole vote."],
			["influence", str(election.spent[GameState.PLAYER]), "Influence", spent],
		],
		"goto": "election",
	}


static func unpaid_team(corp: Corp) -> Dictionary:
	return {
		"title": "Mercs walked out",
		"text": "You couldn't pay them, so some found an employer with cash.",
		"facts":
		[
			[
				"swords",
				str(corp.team_level),
				"Team level",
				"The team loses a level each quarter you can't pay it."
			]
		],
		"goto": "mercs",
	}


static func board(state: GameState, met: bool, earned: int, target: int) -> Dictionary:
	var facts := [
		["target", "$%dM" % target, "Board target", "What the board asked you to earn."],
		["coin", "$%dM" % earned, "Income", "What you earned last quarter."],
	]
	if met:
		facts.append(["cash", "+$%dM" % Rules.BOARD_BONUS, "Bonus", "A thank you from the board."])
	else:
		var missed := "%d of %d" % [state.player().strikes, Rules.BOARD_PATIENCE]
		var warning := "Miss %d and you are fired." % Rules.BOARD_PATIENCE
		facts.append(["revolt", missed, "Missed targets", warning])
	var next := Economy.next_board_turn(state.turn + 1)
	if next:
		var figure := "$%dM by Q%d" % [Rules.BOARD_TARGETS[next], next]
		facts.append(["calendar", figure, "Next target", "What the board wants a quarter by then."])
	return {
		"title": "Board review",
		"text": "You %s the board's target." % ("met" if met else "missed"),
		"facts": facts,
	}


## One alert for each of the player's districts that crossed into trouble.
static func warnings(state: GameState) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for district in state.owned_by(state.player()):
		var change := Economy.anger_change(state, district)
		if district.anger + change >= Rules.REVOLT:
			found.append(
				_warning(
					district, "is about to revolt", "revolt", "It throws you out next quarter."
				)
			)
		elif district.anger >= Rules.STRIKE and district.anger - change < Rules.STRIKE:
			found.append(
				_warning(
					district, "is on strike", "strike", "It earns nothing until anger is below 75."
				)
			)
		elif (
			district.anger >= Rules.PROTEST
			and district.anger < Rules.STRIKE
			and district.anger - change < Rules.PROTEST
		):
			found.append(
				_warning(
					district,
					"is protesting",
					"protest",
					"It earns 25% less until anger is below 50."
				)
			)
	return found


static func _warning(district: District, what: String, icon: String, note: String) -> Dictionary:
	return {
		"title": "%s %s" % [district.title(), what],
		"text": "",
		"facts": [[icon, str(district.anger), "Anger", note]],
		"goto": district.index,
	}
