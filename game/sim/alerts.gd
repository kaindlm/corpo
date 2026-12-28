class_name Alerts
extends RefCounted
## Writes the alerts that drive a turn. An alert has a "title" and a "text", and may have:
## "goto", the index of a district or "research", for a button that opens it, and
## "options", which makes it a decision. See Events.


static func welcome(state: GameState) -> Dictionary:
	var target: int = Rules.BOARD_TARGETS[Economy.next_board_turn(1)]
	return {
		"title": "Your first quarter",
		"text":
		(
			(
				"%s has made you regional director of Port Clause. The board wants $%dM a "
				+ "quarter by Q4. Own %d of the nine districts before %s does."
			)
			% [state.player().title(), target, Rules.DISTRICTS_TO_WIN, state.rival().title()]
		),
	}


static func how_to_squeeze() -> Dictionary:
	return {
		"title": "How to squeeze",
		"text":
		(
			(
				"Tap a district to choose what it charges. Higher tiers earn more and raise "
				+ "anger. At %d anger people protest, at %d they strike, and at %d they throw "
				+ "you out. Buy land and upgrades while you can, because your rival is."
			)
			% [Rules.PROTEST, Rules.STRIKE, Rules.REVOLT]
		),
		"goto": Rules.PLAYER_START[0],
	}


static func report(state: GameState, earned: int, left := 0) -> Dictionary:
	var text := (
		"You earned $%dM. %s earned $%dM."
		% [earned, state.rival().title(), Economy.corp_income(state, state.rival())]
	)
	var alert := {"title": "Q%d results" % state.turn}
	var angriest: District = null
	for district in state.owned_by(state.player()):
		if angriest == null or district.anger > angriest.anger:
			angriest = district
	if angriest:
		text += " Your angriest district is %s, at %d." % [angriest.title(), angriest.anger]
		alert.goto = angriest.index
	if left:
		text += " %d,000 people moved out of your districts." % maxi(roundi(left / 1000.0), 1)
	var power := Economy.power_share(state, state.player())
	if power < 1.0:
		var cut := roundi((1.0 - power) * 100)
		text += " You are short of power, which cuts your income by %d%%." % cut
	alert.text = text
	return alert


static func rival_moves(state: GameState, moves: Array[String]) -> Dictionary:
	return {"title": state.rival().title(), "text": " ".join(moves)}


static func revolt(state: GameState, district: District) -> Dictionary:
	var lost := "you" if district.owner == GameState.PLAYER else state.rival().title()
	var text := "Residents changed the locks. The district is independent again"
	if district.owner == GameState.PLAYER:
		text += " and won't deal with you for %d quarters." % Rules.GRUDGE_TURNS
	else:
		text += " and for sale."
	return {
		"title": "%s threw %s out" % [district.title(), lost],
		"text": text,
		"goto": district.index,
	}


static func research_done(tech: String) -> Dictionary:
	return {
		"title": "%s is ready" % Rules.TECHS[tech].name,
		"text": Rules.TECHS[tech].effect,
		"goto": "research",
	}


static func income_level(district: District, change: int) -> Dictionary:
	var pay := roundi(Rules.INCOME_LEVEL_PAY[district.income_level] * 100)
	var text := "Residents got ahead. Accounting is looking into it."
	if change < 0:
		text = "Residents have sold what they could."
	return {
		"title": "%s is now %s" % [district.title(), district.income_level_name().to_lower()],
		"text": text + " The district pays %d%% of the normal price." % pay,
		"goto": district.index,
	}


static func war_declared(state: GameState) -> Dictionary:
	var wants := "up to $%dM" % Rules.REPARATIONS
	var alert := {"title": "%s has declared war" % state.rival().title()}
	if state.war.aim == "district":
		wants = state.districts[state.war.target].title()
		alert.goto = state.war.target
	elif state.war.aim == "votes":
		wants = "%d%% of the vote in the next election" % Rules.WAR_VOTES
	alert.text = (
		"It wants %s. The war lasts up to %d quarters, and anger rises everywhere until it ends."
		% [wants, Rules.WAR_TURNS]
	)
	return alert


## News is what War.fight returned.
static func war_news(state: GameState, news: Dictionary) -> Dictionary:
	if not news.has("winner"):
		var plans: Array[String] = []
		for corp in state.corps:
			var plan: String = Rules.PLAN_NAMES[news.plans[corp.index]]
			plans.append(plan.to_lower() if corp.team_level else "nobody")
		var text := "You sent %s and they sent %s. The score is %+d, and %d ends it."
		var score := War.player_score(state)
		return {
			"title": "War, quarter %d of %d" % [state.war.turns, Rules.WAR_TURNS],
			"text": text % [plans[0], plans[1], score, Rules.WAR_GOAL],
		}
	if news.winner == -1:
		return {"title": "The war ended in a draw", "text": "Both sides have announced a victory."}
	var won: bool = news.winner == GameState.PLAYER
	var alert := {"title": "You won the war" if won else "You lost the war"}
	if news.district >= 0:
		var place := state.districts[news.district].title()
		alert.text = "%s is yours now." % place if won else "%s belongs to them now." % place
		alert.goto = news.district
	elif news.votes:
		var side := "yours" if won else "theirs"
		alert.text = "%d%% of the next vote is already %s." % [news.votes, side]
	else:
		alert.text = ("They paid you $%dM." if won else "You paid them $%dM.") % news.paid
	return alert


static func election_due(state: GameState) -> Dictionary:
	var votes := Elections.poll(state)
	var text := (
		(
			"%d%% of residents will vote for you and %d%% for %s. The rest are split by how much "
			+ "influence each of you spends. The winner earns %d%% more."
		)
		% [
			roundi(votes[GameState.PLAYER]),
			roundi(votes[GameState.RIVAL]),
			state.rival().title(),
			roundi(Rules.CITY_HALL_INCOME * 100)
		]
	)
	return {"title": "Election this quarter", "text": text, "goto": "election"}


## The election is what Elections.hold returned.
static func election_result(state: GameState, election: Dictionary) -> Dictionary:
	var won: bool = election.winner == GameState.PLAYER
	var who := "You" if won else state.rival().title()
	var text := (
		"You got %d%% of the vote. You spent %d influence and they spent %d."
		% [election.votes, election.spent[GameState.PLAYER], election.spent[GameState.RIVAL]]
	)
	return {"title": "%s won city hall" % who, "text": text}


static func unpaid_team(corp: Corp) -> Dictionary:
	var text := "You couldn't pay your mercs, so some found an employer with cash. "
	if corp.team_level:
		text += "The team is down to level %d." % corp.team_level
	else:
		text += "The team is gone."
	return {"title": "Mercs walked out", "text": text}


static func board(state: GameState, met: bool, earned: int, target: int) -> Dictionary:
	var next := Economy.next_board_turn(state.turn + 1)
	var text := "The board asked for $%dM and you earned $%dM. " % [target, earned]
	if met:
		text += "It has released a $%dM bonus." % Rules.BOARD_BONUS
	else:
		text += (
			"That is miss %d. Miss %d and you are fired."
			% [state.player().strikes, Rules.BOARD_PATIENCE]
		)
	if next:
		text += " The next target is $%dM by Q%d." % [Rules.BOARD_TARGETS[next], next]
	return {"title": "Board review", "text": text}


## One alert for each of the player's districts that crossed into trouble.
static func warnings(state: GameState) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for district in state.owned_by(state.player()):
		var change := Economy.anger_change(state, district)
		if district.anger + change >= Rules.REVOLT:
			found.append(
				_warning(district, "is about to revolt", "It will throw you out next quarter.")
			)
		elif district.anger >= Rules.STRIKE and district.anger - change < Rules.STRIKE:
			found.append(
				_warning(district, "is on strike", "It earns nothing until anger is below 75.")
			)
		elif (
			district.anger >= Rules.PROTEST
			and district.anger < Rules.STRIKE
			and district.anger - change < Rules.PROTEST
		):
			found.append(
				_warning(district, "is protesting", "It earns 25% less until anger is below 50.")
			)
	return found


static func _warning(district: District, what: String, text: String) -> Dictionary:
	return {
		"title": "%s %s" % [district.title(), what],
		"text": text + " Anger is at %d." % district.anger,
		"goto": district.index,
	}
