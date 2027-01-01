class_name TurnRunner
extends RefCounted
## Ends a turn: the rival moves, people react, money comes in and new alerts are written.


static func can_end(state: GameState) -> bool:
	return state.alerts.is_empty() and not state.is_over()


static func end_turn(state: GameState) -> bool:
	if not can_end(state):
		return false
	var was_at_war := state.is_at_war()
	var ranks := _ranks(state)
	var lines := Rival.play(state, state.rival())
	var war_news := War.fight(state) if was_at_war else {}
	lines.append_array(Recap.war_news(state, war_news))
	if state.is_at_war() and not was_at_war:
		lines.append(Recap.war_declared(state))
	var election := Elections.hold(state)
	if election:
		lines.append(Recap.election(election))
	if _check_control(state):
		return true
	var incomes := state.districts.map(func(d: District) -> int: return Economy.income(state, d))
	var report := Recap.write(state, [], incomes)
	var earned := Economy.corp_income(state, state.player())
	for corp in state.corps:
		corp.cash += Economy.corp_income(state, corp)
	report.facts = Recap.totals(state)
	if _pay_teams(state):
		lines.append(Recap.unpaid_team(state.player()))
	# The quarter's production comes before its finished work counts.
	_produce(state)
	lines.append_array(Works.advance(state))
	_shift_moods(state)
	var back := Relations.end_turn(state)
	if back:
		lines.append(Recap.donation_back(back))
	_gain_experience(state, was_at_war, war_news)
	lines.append_array(_revolts(state))
	var moves := Neighborhoods.end_turn(state)
	for index: int in moves.changed:
		if state.districts[index].owner == GameState.PLAYER:
			lines.append(Recap.income_level(state.districts[index], moves.changed[index]))
	if moves.left:
		lines.append(Recap.moved_out(moves.left))
	_check_board(state, earned, lines)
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
		lines.append(Recap.election_due(state))
	lines.append_array(Recap.warnings(state))
	lines.append_array(_new_ranks(state, ranks))
	report.title = "Q%d" % state.turn
	report.recap = Recap.in_order(lines)
	state.recap = report
	state.alerts.append(report)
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
	var lines: Array[Dictionary] = []
	for district in state.districts:
		if district.owner == District.NOBODY or district.anger < Rules.REVOLT:
			continue
		lines.append(Recap.revolt(state, district))
		Works.drop(district)
		district.grudge_against = district.owner
		district.grudge_until = state.turn + Rules.GRUDGE_TURNS
		district.owner = District.NOBODY
		district.leader = null
		district.tier = 0
		district.anger = Rules.ANGER_AFTER_REVOLT
	return lines


## Calm districts teach their leaders. Captains learn from every quarter, and most from a war.
static func _gain_experience(state: GameState, was_at_war: bool, war_news: Dictionary) -> void:
	for district in state.districts:
		if district.leader and district.anger < Rules.PROTEST:
			district.leader.experience += Rules.CALM_EXPERIENCE
	for corp in state.corps:
		if corp.captain == null:
			continue
		corp.captain.experience += Rules.WAR_EXPERIENCE if was_at_war else Rules.PEACE_EXPERIENCE
		if war_news.get("winner", District.NOBODY) == corp.index:
			corp.captain.experience += Rules.VICTORY_EXPERIENCE


## A team that can't be paid loses a level. Returns whether that happened to the player.
static func _pay_teams(state: GameState) -> bool:
	var unpaid := false
	for corp in state.corps:
		if corp.cash >= War.upkeep(corp):
			corp.cash -= War.upkeep(corp)
			continue
		corp.team_level -= 1
		if corp.team_level == 0:
			corp.captain = null
		unpaid = unpaid or corp.index == GameState.PLAYER
	return unpaid


static func _produce(state: GameState) -> void:
	for corp in state.corps:
		var made := Economy.production(state, corp)
		corp.science += made.science
		corp.materials += made.materials
		corp.influence += made.influence


## The rank of everyone who works for the player.
static func _ranks(state: GameState) -> Dictionary:
	var ranks := {}
	for leader in Staff.of(state, state.player()):
		ranks[leader] = leader.rank()
	return ranks


static func _new_ranks(state: GameState, before: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for district in state.owned_by(state.player()):
		if district.leader and district.leader.rank() > before.get(district.leader, 1):
			lines.append(Recap.rank_up(district.leader, district.index))
	var captain := state.player().captain
	if captain and captain.rank() > before.get(captain, 1):
		lines.append(Recap.rank_up(captain, "mercs"))
	return lines


static func _check_board(state: GameState, earned: int, lines: Array[Dictionary]) -> void:
	if not Rules.BOARD_TARGETS.has(state.turn):
		return
	var target: int = Rules.BOARD_TARGETS[state.turn]
	var player := state.player()
	var met := earned >= target
	if met:
		player.cash += Rules.BOARD_BONUS
	else:
		player.strikes += 1
	lines.append(Recap.board(state, met, earned, target))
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
