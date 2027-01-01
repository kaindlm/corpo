class_name TurnRunner
extends RefCounted
## Ends a turn: the rival moves, people react, money comes in and new alerts are written.


static func can_end(state: GameState) -> bool:
	return state.alerts.is_empty() and not state.is_over()


static func end_turn(state: GameState) -> bool:
	if not can_end(state):
		return false
	var was_at_war := state.is_at_war()
	var rival_moves := Rival.play(state, state.rival())
	var war_news := War.fight(state) if was_at_war else {}
	var election := Elections.hold(state)
	if _check_control(state):
		return true
	var earned := 0
	var incomes := state.districts.map(func(d: District) -> int: return Economy.income(state, d))
	var report := Alerts.report(state, incomes)
	var losses: Array[Dictionary] = []
	for corp in state.corps:
		var amount := Economy.corp_income(state, corp)
		corp.cash += amount
		if corp.index == GameState.PLAYER:
			earned = amount
	var unpaid := _pay_teams(state)
	_shift_moods(state)
	losses = _revolts(state)
	var moves := Neighborhoods.end_turn(state)
	report.facts = Alerts.report_facts(state, moves.left)
	state.alerts.append(report)
	if not rival_moves.is_empty():
		state.alerts.append(Alerts.rival_moves(state, rival_moves))
	if state.is_at_war() and not was_at_war:
		state.alerts.append(Alerts.war_declared(state))
	elif war_news:
		state.alerts.append(Alerts.war_news(state, war_news))
	if election:
		state.alerts.append(Alerts.election_result(state, election))
	if unpaid:
		state.alerts.append(Alerts.unpaid_team(state.player()))
	state.alerts.append_array(losses)
	for index: int in moves.changed:
		if state.districts[index].owner == GameState.PLAYER:
			state.alerts.append(Alerts.income_level(state.districts[index], moves.changed[index]))
	_produce(state)
	_finish_research(state)
	_check_board(state, earned)
	if not state.is_over():
		_check_control(state)
	if not state.is_over() and state.turn >= Rules.LAST_TURN:
		_final_count(state)
	if state.is_over():
		return true
	state.turn += 1
	for corp in state.corps:
		corp.schemes = 0
	for district in state.districts:
		district.campaigned = false
	if state.turn in Rules.ELECTION_TURNS:
		state.alerts.append(Alerts.election_due(state))
	state.alerts.append_array(Alerts.warnings(state))
	var event := Events.draw(state)
	if not event.is_empty():
		state.alerts.append(event)
	return true


## Takes the first alert off the list. A decision needs a choice that the player can afford.
static func clear_alert(state: GameState, option := -1) -> bool:
	if state.alerts.is_empty():
		return false
	var alert := state.alerts[0]
	if alert.has("options"):
		if option < 0 or option >= alert.options.size():
			return false
		if not Events.can_choose(state, alert, option):
			return false
		Events.choose(state, alert, option)
	state.alerts.pop_front()
	_check_control(state)
	return true


static func _shift_moods(state: GameState) -> void:
	# Work out every change first, so the order of the districts doesn't matter.
	var changes := state.districts.map(
		func(d: District) -> int: return Economy.anger_change(state, d)
	)
	for i in changes.size():
		var district := state.districts[i]
		district.add_anger(changes[i])
		if district.owner != District.NOBODY and state.corps[district.owner].has_tech("happy"):
			district.anger = mini(district.anger, Trees.HAPPY_ANGER)


static func _revolts(state: GameState) -> Array[Dictionary]:
	var alerts: Array[Dictionary] = []
	for district in state.districts:
		if district.owner == District.NOBODY or district.anger < Rules.REVOLT:
			continue
		alerts.append(Alerts.revolt(state, district))
		district.grudge_against = district.owner
		district.grudge_until = state.turn + Rules.GRUDGE_TURNS
		district.owner = District.NOBODY
		district.tier = 0
		district.anger = Rules.ANGER_AFTER_REVOLT
	return alerts


## A team that can't be paid loses a level. Returns whether that happened to the player.
static func _pay_teams(state: GameState) -> bool:
	var unpaid := false
	for corp in state.corps:
		if corp.cash >= War.upkeep(corp):
			corp.cash -= War.upkeep(corp)
			continue
		corp.team_level -= 1
		unpaid = unpaid or corp.index == GameState.PLAYER
	return unpaid


static func _produce(state: GameState) -> void:
	for corp in state.corps:
		var made := Economy.production(state, corp)
		corp.science += made.science
		corp.materials += made.materials
		corp.influence += made.influence


static func _finish_research(state: GameState) -> void:
	for corp in state.corps:
		if corp.researching.is_empty():
			continue
		if not corp.has_tech(corp.researching):
			var cost: int = Rules.TECHS[corp.researching].science
			if corp.science < cost:
				continue
			corp.science -= cost
			corp.techs.append(corp.researching)
			for district in state.owned_by(corp):
				corp.cash += Trees.PATENT_PAY if district.has_top("labs") else 0
		if corp.index == GameState.PLAYER:
			state.alerts.append(Alerts.research_done(corp.researching))
		corp.researching = ""


static func _check_board(state: GameState, earned: int) -> void:
	if not Rules.BOARD_TARGETS.has(state.turn):
		return
	var target: int = Rules.BOARD_TARGETS[state.turn]
	var player := state.player()
	var met := earned >= target
	if met:
		player.cash += Rules.BOARD_BONUS
	else:
		player.strikes += 1
	state.alerts.append(Alerts.board(state, met, earned, target))
	if player.strikes >= Rules.BOARD_PATIENCE:
		_finish(state, false, "The board has thanked you for your service and kept your badge.")


static func _check_control(state: GameState) -> bool:
	if state.is_over():
		return true
	var mine := state.owned_by(state.player()).size()
	var theirs := state.owned_by(state.rival()).size()
	var rival_name := state.rival().title()
	if mine == 0:
		_finish(state, false, "Your last district is gone, and so is your parking space.")
	elif theirs == 0:
		_finish(state, true, "%s has no districts left. You bought its logo." % rival_name)
	elif Elections.ruler(state) == GameState.PLAYER:
		_finish(state, true, "You won every election by a landslide. The next one is cancelled.")
	elif Elections.ruler(state) == GameState.RIVAL:
		_finish(state, false, "%s won every election by a landslide." % rival_name)
	elif mine >= Rules.DISTRICTS_TO_WIN:
		_finish(state, true, "You own %d of 9 districts. City hall has asked for a job." % mine)
	elif theirs >= Rules.DISTRICTS_TO_WIN:
		_finish(state, false, "%s owns %d of 9 districts, and your lease." % [rival_name, theirs])
	return state.is_over()


static func _final_count(state: GameState) -> void:
	var mine := Economy.corp_value(state, state.player())
	var theirs := Economy.corp_value(state, state.rival())
	var numbers := "You are worth $%dM. %s is worth $%dM." % [mine, state.rival().title(), theirs]
	_finish(state, mine >= theirs, "The board has closed the books. " + numbers)


static func _finish(state: GameState, won: bool, reason: String) -> void:
	state.result = {"won": won, "reason": reason}
	state.alerts.clear()
