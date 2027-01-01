extends GutTest
## Merc teams and wars.

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()
	_state.turn = Rules.FIRST_WAR_TURN
	for corp in _state.corps:
		corp.cash = 500
		corp.materials = 50
		corp.team_level = 1
		corp.plan = "guard"


## Starts a war for the player, with the score almost where it ends.
func _nearly_over(score: float, aim := "money", target: District = null) -> void:
	assert_true(WarActions.declare_war(_state, _state.player(), aim, target))
	_state.war.score = score
	_state.war.turns = Rules.WAR_TURNS - 1


func test_teams_cost_money_materials_and_time() -> void:
	var player := _state.player()
	player.team_level = 0
	assert_false(WarActions.train_team(_state, player), "nobody to train")
	assert_false(WarActions.set_plan(player, "raid"))
	assert_true(WarActions.hire_team(player))
	assert_false(WarActions.hire_team(player), "one team each")
	assert_eq(player.cash, 500 - Rules.TEAM_COST)
	assert_eq(player.materials, 50 - Rules.TEAM_MATERIALS)
	for i in Rules.HIRE_TIME:
		Works.advance(_state)
	assert_eq(player.team_level, 1)
	assert_not_null(player.captain)
	assert_true(WarActions.train_team(_state, player))
	assert_false(WarActions.train_team(_state, player), "one job at a time")
	for i in Rules.TRAIN_TIME:
		assert_eq(player.team_level, 1, "the new level counts once it is trained")
		Works.advance(_state)
	assert_eq(player.team_level, 2)
	player.team_level = Rules.MAX_TEAM_LEVEL
	assert_false(WarActions.train_team(_state, player))
	player.team_level = 1
	player.materials = 0
	assert_false(WarActions.train_team(_state, player))


func test_an_unpaid_team_loses_a_level_and_cash_stays_above_zero() -> void:
	_state.player().team_level = 2
	_state.player().cash = 0
	_state.rival().cash = 0
	for district in _state.owned_by(_state.player()):
		district.anger = Rules.STRIKE
	TurnRunner.end_turn(_state)
	assert_eq(_state.player().team_level, 1)
	assert_eq(_state.player().cash, 0)
	assert_true(
		_state.recap.recap.any(func(l: Dictionary) -> bool: return l.name == "Unpaid mercs left")
	)


func test_each_plan_beats_one_other() -> void:
	var player := _state.player()
	var rival := _state.rival()
	for pair: Array in [["press", "raid"], ["raid", "guard"], ["guard", "press"]]:
		player.plan = pair[0]
		rival.plan = pair[1]
		assert_eq(War.edge(player, rival), 1, pair[0])
		assert_eq(War.edge(rival, player), -1, pair[1])
	rival.plan = player.plan
	assert_eq(War.edge(player, rival), 0)
	player.team_level = 3
	rival.team_level = 0
	assert_eq(War.edge(player, rival), 3, "plans don't matter against nobody")


func test_war_needs_a_team_money_and_peace() -> void:
	var player := _state.player()
	player.team_level = 0
	assert_false(WarActions.declare_war(_state, player, "money"))
	player.team_level = 1
	_state.turn = Rules.FIRST_WAR_TURN - 1
	assert_false(WarActions.declare_war(_state, player, "money"), "too early")
	_state.turn = Rules.FIRST_WAR_TURN
	_state.truce_until = _state.turn + 2
	assert_false(WarActions.declare_war(_state, player, "money"), "truce")
	_state.truce_until = 0
	assert_false(
		WarActions.declare_war(_state, player, "district", _state.districts[8]), "own district"
	)
	assert_true(WarActions.declare_war(_state, player, "district", _state.districts[0]))
	assert_eq(player.cash, 500 - Rules.WAR_COST)
	assert_eq(player.schemes, 1)
	assert_false(WarActions.declare_war(_state, _state.rival(), "money"), "one war at a time")
	assert_false(Schemes.make_truce(_state, _state.rival()), "too late for a truce")


func test_war_angers_everyone_and_pressing_angers_more() -> void:
	var mine := _state.districts[8]
	var change := Economy.anger_change(_state, mine)
	WarActions.declare_war(_state, _state.player(), "money")
	assert_eq(Economy.anger_change(_state, mine), change + Rules.WAR_ANGER)
	_state.player().plan = "press"
	assert_eq(Economy.anger_change(_state, mine), change + Rules.WAR_ANGER + Rules.PRESS_ANGER)


func test_guarding_adds_security_only_with_a_team() -> void:
	var mine := _state.districts[8]
	var guarded := Economy.security(_state, mine)
	_state.player().team_level = 0
	assert_eq(Economy.security(_state, mine), guarded - Rules.GUARD_SECURITY)


func test_raids_take_money_during_a_war() -> void:
	var player := _state.player()
	WarActions.declare_war(_state, player, "money")
	WarActions.set_plan(player, "raid")
	var cash := player.cash
	War.fight(_state)
	assert_eq(player.cash, cash + Rules.RAID_CASH)
	assert_eq(_state.rival().cash, 500 - Rules.RAID_CASH)


func test_winning_takes_the_district() -> void:
	var target := _state.districts[0]
	target.anger = 10
	_nearly_over(Rules.WAR_GOAL, "district", target)
	var news := War.fight(_state)
	assert_eq(news.winner, GameState.PLAYER)
	assert_eq(target.owner, GameState.PLAYER)
	assert_eq(target.anger, Rules.OCCUPIED_ANGER)
	assert_false(_state.is_at_war())


func test_a_district_that_left_the_loser_is_replaced_by_money() -> void:
	var target := _state.districts[0]
	_nearly_over(Rules.WAR_GOAL, "district", target)
	target.owner = District.NOBODY
	var news := War.fight(_state)
	assert_eq(news.paid, Rules.REPARATIONS)
	assert_eq(target.owner, District.NOBODY)


func test_a_defender_that_holds_is_paid_what_the_attacker_has() -> void:
	_nearly_over(-Rules.WAR_GOAL)
	_state.player().cash = 25
	var news := War.fight(_state)
	assert_eq(news.winner, GameState.RIVAL)
	assert_eq(news.paid, 25)
	assert_eq(_state.player().cash, 0)


func test_a_close_war_is_a_draw_and_peace_follows() -> void:
	_nearly_over(0.0)
	var news := War.fight(_state)
	assert_eq(news.winner, -1)
	_state.turn += Rules.PEACE_TURNS
	_state.rival().schemes = 0
	assert_false(WarActions.can_declare_war(_state, _state.rival()))
	_state.turn += 1
	assert_true(WarActions.can_declare_war(_state, _state.rival()))


func test_the_score_is_shown_from_the_players_side() -> void:
	WarActions.declare_war(_state, _state.rival(), "money")
	_state.war.score = 20.0
	assert_eq(War.player_score(_state), -20)


func test_votes_won_in_a_war_count_once() -> void:
	_nearly_over(Rules.WAR_GOAL, "votes")
	assert_eq(War.fight(_state).votes, Rules.WAR_VOTES)
	assert_eq(_state.vote_shift, Rules.WAR_VOTES)
	_state.turn = Rules.ELECTION_TURNS[0]
	Elections.hold(_state)
	assert_eq(_state.vote_shift, 0)
	_state.turn = Rules.LAST_TURN
	_state.player().schemes = 0
	assert_false(WarActions.declare_war(_state, _state.player(), "votes"), "no election left")


func test_every_quarter_of_a_war_is_in_the_recap() -> void:
	WarActions.declare_war(_state, _state.player(), "district", _state.districts[0])
	# Without cash the rival can't buy enough of the city to end the game early.
	_state.rival().cash = 0
	var quarters := 0
	while _state.is_at_war():
		_state.alerts.clear()
		for district in _state.districts:
			district.anger = 0
		TurnRunner.end_turn(_state)
		quarters += 1
		var about: Array = _state.recap.recap.filter(
			func(l: Dictionary) -> bool: return l.part == Recap.WAR and l.name.begins_with("War")
		)
		assert_eq(about.size(), 1)
	assert_between(quarters, 1, Rules.WAR_TURNS)


func test_a_war_survives_saving() -> void:
	WarActions.declare_war(_state, _state.player(), "district", _state.districts[0])
	War.fight(_state)
	var copy := GameState.from_data(bytes_to_var(var_to_bytes(_state.to_data())))
	assert_eq(copy.to_data(), _state.to_data())
	assert_eq(War.fight(copy), War.fight(_state))


func test_the_rival_runs_a_team_and_starts_wars() -> void:
	_state.rival().team_level = 0
	_state.rival().cash = 5000
	var moves := Rival.play(_state, _state.rival(), 0.0, 1.0)
	assert_true(moves.any(func(l: Dictionary) -> bool: return l.kind == "hire"))
	Works.advance(_state)
	_state.rival().schemes = 0
	Rival.play(_state, _state.rival(), 0.0, 1.0)
	assert_true(_state.is_at_war())
	assert_eq(_state.war.attacker, GameState.RIVAL)
