extends GutTest
## Work that takes several quarters, and the recap that tells about it.

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()
	for corp in _state.corps:
		corp.cash = 1000
		corp.materials = 100
		corp.influence = 50


func _mine() -> District:
	return _state.districts[8]


func _lines(name: String) -> Array:
	return _state.recap.recap.filter(func(l: Dictionary) -> bool: return l.name == name)


func test_an_upgrade_is_paid_at_once_and_done_when_the_quarters_are_over() -> void:
	var player := _state.player()
	_mine().anger = 0
	_state.rival().cash = 0
	var influence := player.influence
	assert_true(Actions.upgrade(_state, player, _mine(), "ads"))
	assert_eq(player.influence, influence - Rules.UPGRADE_UNITS[1], "media pays in influence")
	assert_false(Actions.upgrade(_state, player, _mine(), "ads"), "one job at a time")
	var started := _state.turn
	while _mine().building > 0:
		assert_eq(_mine().level, 1)
		_state.alerts.clear()
		TurnRunner.end_turn(_state)
	assert_eq(_mine().level, 2)
	assert_eq(_state.turn, started + Rules.UPGRADE_TIME[1])
	assert_eq(_lines(_mine().title())[0].result, "Level 2")


func test_every_industry_pays_with_what_fits_it() -> void:
	for industry: String in Rules.INDUSTRIES:
		_mine().industry = industry
		assert_has(["materials", "science", "influence"], Costs.upgrade_resource(_mine()))
		assert_gt(Costs.upgrade_units(_state.player(), _mine(), "ads"), 0)


func test_a_new_building_earns_nothing_until_it_opens() -> void:
	var lot := _state.districts[6]
	assert_true(Actions.buy(_state, _state.player(), lot, "factory"))
	var made: int = Economy.production(_state, _state.player()).materials
	assert_eq(Economy.income(_state, lot), 0)
	for i in Rules.BUILD_TIME:
		Works.advance(_state)
	assert_gt(Economy.income(_state, lot), 0)
	assert_gt(Economy.production(_state, _state.player()).materials, made)


func test_a_strike_pauses_work() -> void:
	Actions.upgrade(_state, _state.player(), _mine(), "ads")
	var left := _mine().building
	_mine().anger = Rules.STRIKE
	Works.advance(_state)
	assert_eq(_mine().building, left)
	assert_eq(Works.under_way(_state, _state.player()).size(), 1)


func test_a_new_owner_loses_the_work() -> void:
	Actions.upgrade(_state, _state.player(), _mine(), "ads")
	Actions.transfer(_mine(), _state.rival())
	assert_eq(_mine().building, 0)
	assert_eq(_mine().level, 1)
	var lot := _state.districts[6]
	Actions.buy(_state, _state.player(), lot, "clinic")
	Works.drop(lot)
	assert_true(lot.is_vacant(), "an unfinished building becomes a lot again")


func test_new_work_needs_spare_power_but_a_plant_does_not() -> void:
	_mine().level = Rules.BASE_POWER - 1
	assert_eq(Economy.spare_power(_state, _state.player()), 0)
	var lot := _state.districts[6]
	assert_false(Actions.upgrade(_state, _state.player(), _state.districts[7], "gated"))
	assert_has(Refusals.upgrade(_state, _state.player(), _state.districts[7], "gated"), "power")
	assert_false(Actions.buy(_state, _state.player(), lot, "clinic"))
	assert_true(Actions.buy(_state, _state.player(), lot, "power"))


func test_work_under_way_counts_against_spare_power() -> void:
	var spare := Economy.spare_power(_state, _state.player())
	Actions.upgrade(_state, _state.player(), _mine(), "ads")
	assert_eq(Economy.spare_power(_state, _state.player()), spare - 1)


func test_work_survives_saving() -> void:
	Actions.upgrade(_state, _state.player(), _mine(), "ads")
	Actions.research(_state.player(), "concrete")
	TurnRunner.end_turn(_state)
	var copy := GameState.from_data(bytes_to_var(var_to_bytes(_state.to_data())))
	assert_eq(copy.to_data(), _state.to_data())
	assert_eq(Works.under_way(copy, copy.player()), Works.under_way(_state, _state.player()))


func test_only_decisions_follow_the_recap() -> void:
	for i in 10:
		if _state.is_over():
			break
		_state.alerts.clear()
		TurnRunner.end_turn(_state)
		for alert in _state.alerts.slice(1):
			assert_has(alert, "options")
