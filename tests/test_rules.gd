extends GutTest

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()


func _mine() -> District:
	return _state.districts[8]


func _theirs() -> District:
	return _state.districts[0]


func test_each_corp_starts_with_two_districts() -> void:
	for corp in _state.corps:
		assert_eq(_state.owned_by(corp).size(), 2)
	assert_eq(_state.player().id, "lagoon")
	assert_eq(_state.rival().id, "bridge")


func test_neighbors_share_a_side() -> void:
	assert_eq(Rules.neighbors(4), [1, 3, 5, 7] as Array[int])
	assert_eq(Rules.neighbors(0), [1, 3] as Array[int])
	assert_eq(Rules.neighbors(8), [5, 7] as Array[int])


func test_higher_tiers_earn_more_and_anger_more() -> void:
	for tier in range(1, 4):
		assert_gt(Economy.income(_state, _mine(), tier), Economy.income(_state, _mine(), tier - 1))
		assert_gt(
			Economy.anger_change(_state, _mine(), tier),
			Economy.anger_change(_state, _mine(), tier - 1)
		)


func test_anger_cuts_income() -> void:
	var calm := Economy.income(_state, _mine())
	_mine().anger = Rules.PROTEST
	assert_between(Economy.income(_state, _mine()), 1, calm - 1)
	_mine().anger = Rules.STRIKE
	assert_eq(Economy.income(_state, _mine()), 0)
	_state.player().techs.append("scabs")
	assert_gt(Economy.income(_state, _mine()), 0)


func test_neighbor_effects() -> void:
	var clinic := _state.districts[3]
	clinic.owner = GameState.PLAYER
	_state.districts[0].industry = "media"
	_state.districts[4].industry = "media"
	var income := Economy.income(_state, clinic)
	var change := Economy.anger_change(_state, clinic)
	_state.districts[4].industry = "factory"
	assert_gt(Economy.income(_state, clinic), income, "factories bring patients")
	assert_eq(Economy.anger_change(_state, clinic), change + Rules.SMOG_ANGER)
	_state.districts[4].owner = GameState.PLAYER
	_state.districts[4].industry = "media"
	assert_eq(Economy.anger_change(_state, clinic), change - Rules.MEDIA_CALM)


func test_buying_costs_money_and_changes_the_owner() -> void:
	var clinic := _state.districts[3]
	_state.player().cash = Economy.price(_state, _state.player(), clinic)
	assert_true(Actions.buy(_state, _state.player(), clinic))
	assert_eq(clinic.owner, GameState.PLAYER)
	assert_eq(_state.player().cash, 0)
	assert_false(Actions.buy(_state, _state.player(), _state.districts[5]), "no money left")


func test_a_vacant_lot_needs_an_industry() -> void:
	var lot := _state.districts[6]
	_state.player().cash = 500
	assert_false(Actions.buy(_state, _state.player(), lot))
	assert_false(Actions.buy(_state, _state.player(), _state.districts[3], "power"))
	assert_true(Actions.buy(_state, _state.player(), lot, "clinic"))
	assert_eq(lot.industry, "clinic")


func test_nobody_can_run_a_district_they_do_not_own() -> void:
	_state.player().cash = 500
	assert_false(Actions.set_tier(_state.player(), _theirs(), 3))
	assert_false(Actions.upgrade(_state, _state.player(), _theirs(), "robots"))
	assert_eq(Relations.run(_state, _state.player(), _theirs()), "")
	assert_false(Actions.buy(_state, _state.player(), _theirs()))
	assert_eq(_state.player().cash, 500)


func test_upgrades_stop_at_the_top_level() -> void:
	_state.player().cash = 1000
	_state.player().influence = 50
	_state.player().techs.append(Trees.BRANCHES.media.ads.needs)
	# One more district's worth of power than it starts with.
	_state.districts[6].owner = GameState.PLAYER
	_state.districts[6].industry = "power"
	for level in range(2, Rules.MAX_LEVEL + 1):
		assert_true(Actions.upgrade(_state, _state.player(), _mine(), "ads"))
		while _mine().building:
			Works.advance(_state)
		assert_eq(_mine().level, level)
	assert_false(Actions.upgrade(_state, _state.player(), _mine(), "ads"))


func test_one_campaign_a_turn_in_each_district() -> void:
	_mine().anger = 40
	assert_eq(Relations.run(_state, _state.player(), _mine()), "calmed")
	assert_eq(_mine().anger, 40 - Rules.CAMPAIGN_CALM)
	assert_eq(Relations.run(_state, _state.player(), _mine(), "donation"), "")


func test_research_is_paid_at_the_start_and_takes_time() -> void:
	var player := _state.player()
	player.techs.append("profiles")
	var costs: int = Rules.TECHS.billing.science
	player.science = costs - 2
	var cash := player.cash
	assert_true(Actions.research(player, "billing"))
	assert_eq(player.cash, cash - 2 * Rules.SCIENCE_PRICE, "cash buys what is missing")
	assert_eq(player.science, 0)
	assert_false(Actions.research(player, "concrete"), "one project at a time")
	for i in Costs.research_time("billing"):
		assert_false(player.has_tech("billing"))
		Works.advance(_state)
	assert_true(player.has_tech("billing"))


func test_schemes_are_once_a_turn_and_stop_for_a_truce() -> void:
	var player := _state.player()
	player.cash = 1000
	assert_ne(Schemes.stir(_state, player, _theirs()), "")
	assert_eq(Schemes.stir(_state, player, _theirs()), "", "already used")
	player.schemes = 0
	assert_true(Schemes.make_truce(_state, player))
	player.schemes = 0
	assert_eq(Schemes.stir(_state, player, _theirs()), "", "truce")
	assert_eq(Schemes.stir(_state, _state.rival(), _mine()), "", "truce holds for both")


func test_security_adds_up_and_lowers_the_odds() -> void:
	assert_eq(Economy.security(_state, _theirs()), Rules.BASE_SECURITY)
	var odds := Economy.stir_chance(_state, _theirs())
	_state.districts[1].industry = "security"
	assert_eq(Economy.security(_state, _theirs()), Rules.BASE_SECURITY + Rules.NEXT_DOOR_SECURITY)
	assert_lt(Economy.stir_chance(_state, _theirs()), odds)
	_state.districts[1].owner = GameState.PLAYER
	assert_eq(Economy.security(_state, _theirs()), Rules.BASE_SECURITY, "only their own counts")
	for district in _state.districts:
		district.owner = GameState.PLAYER
		district.industry = "security"
	assert_eq(Economy.security(_state, _state.districts[4]), Rules.MOST_SECURITY)


func test_stealing_only_takes_what_the_rival_has() -> void:
	var player := _state.player()
	player.cash = 5000
	assert_eq(Schemes.steal(_state, player), "")
	_state.rival().techs.append("concrete")
	var result := "caught"
	while result == "caught":
		player.schemes = 0
		result = Schemes.steal(_state, player)
	assert_eq(result, "concrete")
	assert_true(player.has_tech("concrete"))


func test_a_sale_can_only_be_forced_during_a_strike() -> void:
	_state.player().cash = 1000
	assert_false(Schemes.force_sale(_state, _state.player(), _theirs()))
	_theirs().anger = Rules.STRIKE
	var rival_cash := _state.rival().cash
	assert_true(Schemes.force_sale(_state, _state.player(), _theirs()))
	assert_eq(_theirs().owner, GameState.PLAYER)
	assert_gt(_state.rival().cash, rival_cash)
