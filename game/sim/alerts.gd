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
