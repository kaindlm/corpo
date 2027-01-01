extends GutTest
## District leaders and merc captains.

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()


func _mine() -> District:
	return _state.districts[8]


func _teach(leader: Leader, path: String, steps := 3) -> void:
	for i in steps:
		leader.experience = Leader.needed(leader.skills.size() + 2)
		assert_true(leader.learn(Skills.PATHS[leader.kind][path][i].id))


func test_every_owned_district_has_a_leader() -> void:
	for district in _state.districts:
		assert_eq(district.leader != null, district.owner != District.NOBODY)
	var before := _mine().leader.name
	Actions.transfer(_mine(), _state.rival())
	assert_ne(_mine().leader.name, before)


func test_calm_quarters_bring_ranks_and_points() -> void:
	var leader := _mine().leader
	assert_eq(leader.points(), 0)
	leader.experience = Leader.needed(2) - 1
	_mine().anger = 0
	TurnRunner.end_turn(_state)
	assert_eq(leader.rank(), 2)
	assert_eq(leader.points(), 1)
	assert_true(_state.recap.recap.any(func(l: Dictionary) -> bool: return l.name == leader.name))


func test_a_skill_needs_a_point_and_the_one_before_it() -> void:
	var leader := _mine().leader
	assert_false(Staff.learn(_state, _state.player(), leader, "upsell"), "no point")
	leader.experience = Leader.needed(3)
	assert_false(Staff.learn(_state, _state.player(), leader, "no_refunds"), "not open yet")
	assert_true(Staff.learn(_state, _state.player(), leader, "upsell"))
	assert_true(Staff.learn(_state, _state.player(), leader, "no_refunds"))
	assert_false(Staff.learn(_state, _state.player(), leader, "fine_print"), "no points left")
	assert_false(Staff.learn(_state, _state.rival(), leader, "open_door"), "not theirs")


func test_leader_skills_change_their_district() -> void:
	var player := _state.player()
	var earned := Economy.income(_state, _mine())
	var anger := Economy.anger_change(_state, _mine())
	var calm := Economy.campaign_calm(player, _mine())
	var cost := Economy.upgrade_cost(_state, player, _mine())
	var spare := Economy.spare_power(_state, player)
	var time := Costs.upgrade_time(_state, player, _mine())
	for path: String in Skills.PATHS.leader:
		_teach(_mine().leader, path)
	assert_gt(Economy.income(_state, _mine()), earned)
	assert_eq(Economy.anger_change(_state, _mine()), anger - 3)
	assert_eq(Economy.campaign_calm(player, _mine()), calm + 10)
	assert_lt(Economy.upgrade_cost(_state, player, _mine()), cost)
	assert_gt(Economy.spare_power(_state, player), spare)
	assert_eq(Costs.upgrade_time(_state, player, _mine()), time - 1)


func test_captain_skills_change_the_team() -> void:
	var player := _state.player()
	player.team_level = 2
	player.captain = Leader.appoint("captain", 0)
	var upkeep := War.upkeep(player)
	var raid := War.raid_cash(player)
	var owed := War.reparations(player)
	var security := Economy.security(_state, _mine())
	for path: String in Skills.PATHS.captain:
		_teach(player.captain, path)
	assert_lt(War.upkeep(player), upkeep)
	assert_gt(War.raid_cash(player), raid)
	assert_eq(War.reparations(player), owed / 2)
	assert_gt(Economy.security(_state, _mine()), security)
	assert_eq(player.skill("war_score"), 12.0)
	player.team_level = 0
	assert_eq(player.skill("war_score"), 0.0, "a captain without a team does nothing")


func test_every_skill_gives_something_the_rules_read() -> void:
	var known := [
		"income",
		"calm",
		"apology",
		"discount",
		"speed",
		"power",
		"war_score",
		"upkeep",
		"raid",
		"spoils",
		"security",
		"war_calm",
		"loss_cut"
	]
	for kind: String in Skills.PATHS:
		for path: String in Skills.PATHS[kind]:
			for skill: Dictionary in Skills.PATHS[kind][path]:
				for what: String in skill.gives:
					assert_has(known, what)
