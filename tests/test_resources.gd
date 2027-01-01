extends GutTest
## Science, materials, power, income levels and population.

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()


func _mine() -> District:
	return _state.districts[8]


func _city_population() -> int:
	var total := 0
	for district in _state.districts:
		total += district.population
	return total


func test_clinics_make_science_and_factories_make_materials() -> void:
	var player := _state.player()
	var before := Economy.production(_state, player)
	_mine().industry = "clinic"
	_state.districts[7].industry = "factory"
	_state.districts[7].level = 2
	var after := Economy.production(_state, player)
	assert_eq(after.science, before.science + Rules.CLINIC_SCIENCE)
	assert_eq(after.materials, before.materials + 2 * Rules.FACTORY_MATERIALS)
	_mine().anger = Rules.STRIKE
	assert_eq(Economy.production(_state, player).science, before.science, "strikes stop it")


func test_production_arrives_for_both_corps() -> void:
	_state.rival().cash = 0
	var player_materials := _state.player().materials
	var rival_materials := _state.rival().materials
	var rival_makes: int = Economy.production(_state, _state.rival()).materials
	TurnRunner.end_turn(_state)
	assert_eq(_state.player().materials, player_materials + Rules.BASE_MATERIALS)
	assert_eq(_state.rival().materials, rival_materials + rival_makes)


func test_building_and_upgrading_need_materials() -> void:
	var player := _state.player()
	player.cash = 1000
	player.materials = Rules.BUILD_MATERIALS - 1
	assert_false(Actions.buy(_state, player, _state.districts[6], "power"))
	assert_false(Actions.upgrade(_state, player, _mine(), "ads"))
	assert_eq(player.cash, 1000)
	player.materials = Rules.BUILD_MATERIALS + Rules.UPGRADE_MATERIALS[1]
	assert_true(Actions.buy(_state, player, _state.districts[6], "power"))
	assert_true(Actions.upgrade(_state, player, _mine(), "ads"))
	assert_eq(player.materials, 0)
	assert_true(Actions.can_buy(_state, player, _state.districts[3]), "nothing to build there")


func test_a_power_shortage_cuts_income_by_the_same_share() -> void:
	var player := _state.player()
	assert_eq(Economy.power_share(_state, player), 1.0)
	_mine().level = 3
	_state.districts[7].level = 3
	assert_almost_eq(Economy.power_share(_state, player), Rules.BASE_POWER / 6.0, 0.001)
	var short := Economy.income(_state, _mine())
	_state.districts[6].owner = GameState.PLAYER
	_state.districts[6].industry = "power"
	assert_eq(Economy.power_share(_state, player), 1.0)
	assert_almost_eq(float(short), Economy.income(_state, _mine()) * Rules.BASE_POWER / 6.0, 1.0)
	_state.districts[6].anger = Rules.STRIKE
	assert_lt(Economy.power_share(_state, player), 1.0, "a plant on strike makes no power")


func test_prices_move_the_income_level() -> void:
	var expected := {0: 1, 1: 0, 3: -1}
	for tier: int in expected:
		_mine().income_level = 3
		_mine().drift = 0
		_mine().tier = tier
		var changed := {}
		for i in Rules.INCOME_LEVEL_STEP:
			changed.merge(Neighborhoods.end_turn(_state).changed)
			if changed.has(8):
				break
		assert_eq(changed.get(8, 0), expected[tier], "tier %d" % tier)
		assert_eq(_mine().income_level, 3 + expected[tier])


func test_income_levels_stay_within_the_scale() -> void:
	_mine().tier = 3
	_mine().income_level = 0
	for i in 10:
		assert_false(Neighborhoods.end_turn(_state).changed.has(8))
	assert_eq(_mine().income_level, 0)
	_mine().income_level = Rules.INCOME_LEVELS.size() - 1
	_mine().upgrade()
	assert_eq(_mine().income_level, Rules.INCOME_LEVELS.size() - 1)


func test_richer_and_fuller_districts_pay_more() -> void:
	_mine().population = Economy.homes(_mine())
	_mine().level = 3
	_mine().population = Economy.homes(_mine())
	_mine().income_level = 5
	var most := Economy.income(_state, _mine())
	_mine().population /= 2
	var half := Economy.income(_state, _mine())
	assert_almost_eq(float(half), most * 0.75, 1.0)
	_mine().income_level = 0
	assert_lt(Economy.income(_state, _mine()), half)


func test_angry_people_move_and_nobody_vanishes() -> void:
	for district in _state.districts:
		district.population = Economy.homes(district)
	_mine().anger = Rules.PROTEST
	_state.districts[0].anger = 0
	_state.districts[0].population = 10000
	# Only the angry district and its refuge change, apart from the refuge filling up on its own.
	var before := _city_population()
	var grown := roundi((Economy.homes(_state.districts[0]) - 10000) * Rules.MOVING_IN)
	var leaving := roundi(_mine().population * Rules.PROTEST_LEAVING)
	var left: int = Neighborhoods.end_turn(_state).left
	assert_eq(left, leaving)
	assert_eq(_mine().population, Economy.homes(_mine()) - leaving)
	assert_eq(_city_population(), before + grown)


func test_people_stay_when_there_is_nowhere_to_go() -> void:
	for district in _state.districts:
		district.anger = Rules.STRIKE
	var before := _city_population()
	assert_eq(Neighborhoods.end_turn(_state).left, 0)
	assert_eq(_city_population(), before)


func test_the_player_hears_about_income_levels() -> void:
	_mine().tier = 0
	_mine().drift = Rules.INCOME_LEVEL_STEP - 1
	TurnRunner.end_turn(_state)
	var title := "%s is now %s" % [_mine().title(), _mine().income_level_name().to_lower()]
	assert_true(_state.alerts.any(func(a: Dictionary) -> bool: return a.title == title))


func test_the_report_mentions_shortages_and_people_leaving() -> void:
	_mine().level = 3
	_state.districts[7].level = 3
	var titles := func(facts: Array) -> Array:
		return facts.map(func(f: Array) -> String: return f[2])
	var facts := Alerts.report_facts(_state, 4200)
	assert_has(titles.call(facts), "Power shortage")
	assert_has(facts.map(func(f: Array) -> String: return f[1]), "−4k")
	assert_does_not_have(titles.call(Alerts.report_facts(_state, 0)), "Moved out")
