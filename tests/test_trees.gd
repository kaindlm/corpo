# gdlint: disable=max-public-methods
extends GutTest
## Every branch and project does what its text says.

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()
	for district in _state.districts:
		district.owner = District.NOBODY
		district.industry = "housing"
		district.population = 60000
		district.income_level = 3


## Enough power for every test that compares incomes.
func _power_up() -> void:
	_own(8, "power", "", 4)


func _player() -> Corp:
	return _state.player()


## Gives the player a district, which is next to 1, 3, 5 and 7 when it is number 4.
func _own(index: int, industry: String, branch := "", level := 1) -> District:
	return _give(GameState.PLAYER, index, industry, branch, level)


func _give(owner: int, index: int, industry: String, branch: String, level: int) -> District:
	var district := _state.districts[index]
	district.owner = owner
	district.industry = industry
	district.branch = branch
	district.level = level
	district.anger = 0
	return district


## What a district earns on each level of a branch, without rounding to whole millions in between.
func _share(industry: String, branch: String, level: int) -> float:
	var with := _own(4, industry, branch, level)
	var earned := Economy._earned(_state, with, 0)
	with.branch = ""
	return earned / Economy._earned(_state, with, 0)


func test_the_data_fits_together() -> void:
	assert_eq(Trees.BRANCHES.keys(), Rules.INDUSTRIES.keys())
	var seen: Array[String] = []
	for industry: String in Trees.BRANCHES:
		assert_eq(Trees.BRANCHES[industry].size(), 3, industry)
		var needs := {}
		for branch: String in Trees.BRANCHES[industry]:
			var rule: Dictionary = Trees.BRANCHES[industry][branch]
			assert_does_not_have(seen, branch, "Economy tells branches apart by id alone")
			seen.append(branch)
			assert_eq(rule.buildings.size(), Rules.MAX_LEVEL - Trees.FORK_LEVEL + 1, branch)
			assert_has(Trees.PROJECTS, rule.needs)
			needs[rule.needs] = true
		assert_eq(needs.size(), 3, "each branch of %s needs its own project" % industry)
	for tree: String in Trees.RESEARCH:
		var placed := 0
		for step: Array in Trees.steps(tree):
			placed += step.size()
		var listed := Trees.PROJECTS.values().filter(
			func(project: Dictionary) -> bool: return project.tree == tree
		)
		assert_eq(placed, listed.size(), "every project of %s can be reached" % tree)


func test_services_open_with_the_level() -> void:
	var district := _own(4, "media")
	assert_true(Actions.set_tier(_player(), district, 1))
	assert_false(Actions.set_tier(_player(), district, 2))
	district.level = 2
	assert_true(Actions.set_tier(_player(), district, 2))
	assert_false(Actions.set_tier(_player(), district, 3))
	district.level = 3
	assert_true(Actions.set_tier(_player(), district, 3))


func _finish(district: District) -> void:
	while district.building:
		Works.advance(_state)


func test_the_first_upgrade_picks_a_branch_for_good() -> void:
	var district := _own(4, "media")
	_player().cash = 1000
	_player().influence = 100
	assert_false(Actions.upgrade(_state, _player(), district), "no branch")
	assert_false(Actions.upgrade(_state, _player(), district, "grid"), "another industry's branch")
	assert_eq(_player().cash, 1000)
	assert_true(Actions.upgrade(_state, _player(), district, "news"))
	_finish(district)
	assert_eq(district.branch, "news")
	assert_true(Actions.upgrade(_state, _player(), district, "ads"))
	_finish(district)
	assert_eq(district.branch, "news")


func test_the_last_level_needs_its_project() -> void:
	var district := _own(4, "media", "news", 3)
	_player().cash = 1000
	_player().influence = 100
	assert_false(Actions.upgrade(_state, _player(), district))
	_player().techs.append("combat")
	assert_false(Actions.upgrade(_state, _player(), district), "the project of another branch")
	_player().techs.append("sedatives")
	assert_true(Actions.upgrade(_state, _player(), district))
	_finish(district)
	assert_eq(district.level, Rules.MAX_LEVEL)


func test_a_district_keeps_its_branch_when_it_changes_hands() -> void:
	var district := _own(4, "media", "news", 3)
	Actions.transfer(district, _state.rival())
	assert_eq(district.branch, "news")
	assert_eq(district.level, 3)


func test_research_follows_the_tree() -> void:
	_player().cash = 1000
	assert_false(Actions.research(_player(), "scabs"))
	assert_false(Actions.research(_player(), "tenants"), "another corp's own project")
	_player().techs.append("concrete")
	assert_false(Actions.research(_player(), "selfbuild"))
	_player().techs.append("overtime")
	assert_true(Actions.can_research(_player(), "selfbuild"), "one project of a step is enough")
	assert_true(Actions.research(_player(), "scabs"))


func test_stealing_skips_the_steps_before() -> void:
	_state.rival().techs.append("infantry")
	assert_eq(Actions.stealable(_state, _player()), ["infantry"] as Array[String])


func test_branches_that_raise_income() -> void:
	for rule: Array in [
		["power", "meters", 0.15],
		["factory", "contracts", 0.1],
		["clinic", "private", 0.15],
		["housing", "gated", 0.15],
		["media", "ads", 0.15],
	]:
		assert_almost_eq(_share(rule[0], rule[1], 2), 1.0 + rule[2], 0.001, rule[1])
		assert_almost_eq(_share(rule[0], rule[1], 3), 1.0 + 2 * rule[2], 0.001, rule[1])


func test_grid() -> void:
	var plant := _own(4, "power", "grid", 2)
	var supply := Economy.power_supply(_state, _player())
	assert_eq(supply, Rules.BASE_POWER + 2 * Rules.PLANT_POWER + 2)
	plant.level = 3
	assert_eq(Economy.power_supply(_state, _player()), Rules.BASE_POWER + 3 * Rules.PLANT_POWER + 4)
	plant.level = 4
	assert_eq(Economy._extra_income(_state, plant), 20.0, "no more than 10 unused power")
	plant.anger = Rules.STRIKE
	assert_eq(Economy._extra_income(_state, plant), 0.0)


func test_meters_bill_the_neighbors() -> void:
	var plant := _own(4, "power", "meters", 4)
	assert_eq(Economy._extra_income(_state, plant), 0.0, "nobody owns the neighbors")
	var other := _give(GameState.RIVAL, 1, "media", "", 2)
	var expected := 0.15 * Economy._earned(_state, other, 0)
	assert_almost_eq(Economy._extra_income(_state, plant), expected, 0.001)
	_own(3, "power", "meters", 4)
	assert_gt(Economy.income(_state, plant), 0, "two of them next to each other")


func test_blackouts() -> void:
	var near := _give(GameState.RIVAL, 1, "media", "", 1)
	var far := _give(GameState.RIVAL, 0, "media", "", 1)
	var mine := _own(3, "media")
	var plant := _own(4, "power", "blackout", 2)
	assert_almost_eq(Economy.blackout(_state, near), 0.1, 0.001)
	plant.level = 3
	assert_almost_eq(Economy.blackout(_state, near), 0.2, 0.001)
	assert_eq(Economy.blackout(_state, far), 0.0)
	plant.level = 4
	assert_almost_eq(Economy.blackout(_state, near), 0.2, 0.001)
	assert_almost_eq(Economy.blackout(_state, far), 0.1, 0.001)
	assert_eq(Economy.blackout(_state, mine), 0.0)


func test_robots() -> void:
	var plant := _own(4, "factory", "", 2)
	var home := _own(1, "housing")
	assert_eq(Economy.anger_change(_state, home), Rules.TIER_ANGER[0] + 2)
	var made: int = Economy.production(_state, _player()).materials
	plant.branch = "robots"
	assert_eq(Economy.anger_change(_state, home), Rules.TIER_ANGER[0] + 1)
	assert_eq(Economy.production(_state, _player()).materials, made + 1)
	plant.level = 3
	assert_eq(Economy.anger_change(_state, home), Rules.TIER_ANGER[0])
	plant.level = 4
	var calm := Economy._earned(_state, plant, 0)
	made = Economy.production(_state, _player()).materials
	plant.anger = Rules.STRIKE
	assert_almost_eq(Economy._earned(_state, plant, 0), calm * 0.75, 0.001)
	assert_eq(Economy.production(_state, _player()).materials, made)


func test_lifetime_contracts_and_total_subscription() -> void:
	var plant := _own(4, "factory", "contracts", 4)
	assert_eq(Economy.anger_change(_state, plant, 3), Rules.TIER_ANGER[3] - 6)
	assert_eq(Economy.anger_change(_state, plant, 2), Rules.TIER_ANGER[2])
	_player().techs.append("total")
	assert_eq(Economy.anger_change(_state, plant, 3), Rules.TIER_ANGER[3] - 10)


func test_building_kits() -> void:
	var near := _own(1, "media")
	var far := _own(8, "media")
	var full := Economy.upgrade_cost(_state, _player(), near)
	var plant := _own(4, "factory", "kits", 3)
	assert_eq(Economy.upgrade_cost(_state, _player(), near), roundi(full * 0.8))
	assert_eq(Economy.upgrade_cost(_state, _player(), far), full)
	assert_eq(Economy.upgrade_time_saved(_state, _player()), 0)
	plant.level = 4
	assert_eq(Economy.upgrade_cost(_state, _player(), far), roundi(full * 0.8))
	assert_eq(Economy.upgrade_time_saved(_state, _player()), 1)


func test_labs() -> void:
	var clinic := _own(4, "clinic", "labs", 3)
	assert_eq(
		Economy.production(_state, _player()).science,
		Rules.BASE_SCIENCE + 3 * Rules.CLINIC_SCIENCE + 2
	)
	clinic.level = 4
	_player().science = 100
	Actions.research(_player(), "concrete")
	var cash := _player().cash
	while _player().researching:
		Works.advance(_state)
	assert_eq(_player().cash, cash + 30)


func test_penthouse_hospital() -> void:
	var clinic := _own(4, "clinic", "private", 4)
	var usual := Economy._tree_income(_state, _player(), clinic)
	clinic.income_level = 4
	assert_almost_eq(Economy._tree_income(_state, _player(), clinic), usual * 1.4, 0.001)


func test_clean_air() -> void:
	_give(GameState.RIVAL, 0, "factory", "", 1)
	var home := _own(1, "housing")
	var smoggy := Economy.anger_change(_state, home)
	var clinic := _own(4, "clinic", "air", 2)
	assert_eq(Economy.anger_change(_state, home), smoggy - 1)
	clinic.level = 3
	assert_eq(Economy.anger_change(_state, home), smoggy - 2)
	_give(GameState.RIVAL, 3, "factory", "", 1)
	assert_almost_eq(Economy.neighbor_bonus(_state, clinic), 0.3, 0.001)
	clinic.level = 4
	assert_almost_eq(Economy.neighbor_bonus(_state, clinic), 0.6, 0.001)


func test_stacks() -> void:
	var tower := _own(4, "housing", "", 3)
	var homes := Economy.homes(tower)
	var pay := Economy.filled_homes_pay(tower)
	tower.branch = "stacks"
	assert_eq(Economy.homes(tower), homes + 80000)
	assert_eq(Economy.filled_homes_pay(tower), pay, "empty stacks cost nothing")
	tower.anger = Rules.PROTEST
	assert_eq(Elections.poll(_state)[GameState.PLAYER], 0.0)
	tower.level = 4
	assert_gt(Elections.poll(_state)[GameState.PLAYER], 0.0)


func test_private_city() -> void:
	var city := _own(4, "housing", "gated", 4)
	var near := _own(1, "media", "", 3)
	var far := _own(8, "media", "", 3)
	for district: District in [city, near, far]:
		district.tier = 3
		district.drift = 1 - Rules.INCOME_LEVEL_STEP
	Neighborhoods.end_turn(_state)
	assert_eq(city.income_level, 3)
	assert_eq(near.income_level, 3)
	assert_eq(far.income_level, 2)


func test_staff() -> void:
	_power_up()
	var shop := _own(1, "media")
	var usual := Economy._earned(_state, shop, 0)
	var dorm := _own(4, "housing", "staff", 3)
	assert_almost_eq(Economy.neighbor_bonus(_state, dorm), 0.16, 0.001)
	assert_eq(Economy._earned(_state, shop, 0), usual)
	dorm.level = 4
	assert_almost_eq(Economy._earned(_state, shop, 0), usual * 1.1, 0.001)


func test_news() -> void:
	var near := _own(1, "security")
	var far := _own(0, "security")
	var studio := _own(4, "media", "news", 2)
	assert_eq(Economy.anger_change(_state, near), Rules.TIER_ANGER[0] - 2)
	studio.level = 4
	assert_eq(Economy.anger_change(_state, near), Rules.TIER_ANGER[0] - 3)
	assert_eq(Economy.anger_change(_state, far), Rules.TIER_ANGER[0] - 2)


func test_campaigns_and_captive_audience() -> void:
	var studio := _own(4, "media", "campaigns", 3)
	assert_eq(Economy.production(_state, _player()).influence, Rules.BASE_INFLUENCE + 5)
	_player().techs.append("audience")
	assert_eq(Economy.production(_state, _player()).influence, Rules.BASE_INFLUENCE + 10)
	studio.level = 4
	var theirs := _give(GameState.RIVAL, 0, "security", "", 1)
	assert_eq(Economy.anger_change(_state, theirs), Rules.TIER_ANGER[0] + 2)
	assert_eq(Economy.anger_change(_state, studio), Rules.TIER_ANGER[0])


func test_ads_in_the_sky() -> void:
	var studio := _own(4, "media", "ads", 4)
	_own(0, "housing")
	assert_almost_eq(Economy._extra_income(_state, studio), 2.4, 0.001)


func test_patrols() -> void:
	_power_up()
	var near := _own(1, "media")
	var station := _own(4, "security", "patrols", 3)
	assert_eq(Economy.security(_state, near), Rules.BASE_SECURITY + 45)
	var calm := Economy._earned(_state, near, 0)
	near.anger = Rules.PROTEST
	assert_lt(Economy._earned(_state, near, 0), calm)
	station.level = 4
	assert_eq(Economy._earned(_state, near, 0), calm)
	near.anger = Rules.STRIKE
	assert_eq(Economy._earned(_state, near, 0), 0.0)


func test_barracks() -> void:
	var station := _own(4, "security", "barracks", 3)
	assert_eq(Economy.train_cost(_state, _player()), Rules.TRAIN_COST - 16)
	_player().cash = 1000
	_player().materials = 1000
	_player().team_level = Rules.MAX_TEAM_LEVEL
	assert_false(WarActions.train_team(_state, _player()))
	station.level = 4
	assert_true(WarActions.train_team(_state, _player()))


func test_agents_and_listening_walls() -> void:
	var theirs := _give(GameState.RIVAL, 0, "media", "", 1)
	var steal := Economy.steal_odds(_state, _player())
	var stir := Economy.stir_odds(_state, _player(), theirs)
	var station := _own(4, "security", "agents", 3)
	assert_almost_eq(Economy.steal_odds(_state, _player()), steal + 0.2, 0.001)
	assert_almost_eq(Economy.stir_odds(_state, _player(), theirs), stir + 0.2, 0.001)
	_player().techs.append("walls")
	assert_almost_eq(Economy.steal_odds(_state, _player()), steal + 0.3, 0.001)
	_player().cash = 1000
	assert_ne(Actions.stir(_state, _player(), theirs), "")
	assert_eq(Actions.stir(_state, _player(), theirs), "")
	station.level = 4
	assert_ne(Actions.stir(_state, _player(), theirs), "", "a second scheme")
	assert_eq(Actions.stir(_state, _player(), theirs), "")


func test_projects_that_raise_income() -> void:
	for rule: Array in [
		["profiles", "media", 1.05],
		["billing", "media", 1.15],
		["overtime", "power", 1.1],
		["overtime", "media", 1.0],
		["bundles", "clinic", 1.1],
		["bundles", "media", 1.0],
	]:
		var district := _own(4, rule[1])
		var usual := Economy._earned(_state, district, 0)
		_player().techs.append(rule[0])
		assert_almost_eq(Economy._earned(_state, district, 0), usual * rule[2], 0.001, rule[0])
		_player().techs.clear()


func test_other_projects() -> void:
	var clinic := _own(4, "clinic", "", 2)
	var plant := _own(1, "power", "", 2)
	_player().techs.append_array(["control", "genes", "selfbuild", "tenants", "outrage"])
	assert_eq(Economy.power_supply(_state, _player()), Rules.BASE_POWER + 12)
	assert_eq(Economy.production(_state, _player()).science, Rules.BASE_SCIENCE + 6)
	assert_eq(Economy.upgrade_materials(_player(), plant), 0)
	assert_eq(Economy.stir_anger(_player()), Rules.STIR_ANGER + 10)
	var earned := Economy._earned(_state, clinic, 0)
	clinic.population = 0
	assert_eq(Economy._earned(_state, clinic, 0), earned, "android tenants")


func test_merc_projects() -> void:
	_player().team_level = 2
	_player().techs.append_array(["combat", "infantry"])
	assert_eq(War.strength(_player()), 3)
	assert_eq(War.upkeep(_player()), 0)
	_player().team_level = 0
	assert_eq(War.strength(_player()), 0, "no team to enhance")


func test_happiness_controller() -> void:
	var district := _own(4, "media", "", 3)
	district.anger = 48
	district.tier = 3
	_player().techs.append("happy")
	TurnRunner._shift_moods(_state)
	assert_eq(district.anger, 49)


func test_a_saved_game_keeps_branches() -> void:
	_own(4, "media", "news", 3)
	var copy := GameState.from_data(_state.to_data())
	assert_eq(copy.districts[4].branch, "news")


func test_the_rival_uses_the_trees() -> void:
	var branches := {}
	var tops := 0
	for i in 8:
		var state: GameState = SimPlayer.play_game("lagoon", "adjusts", i + 1).state
		for district in state.districts:
			if district.branch:
				branches[district.branch] = true
				assert_gt(district.level, 1)
				tops += int(district.level == Rules.MAX_LEVEL)
			else:
				assert_eq(district.level, 1)
	assert_gt(branches.size(), 6)
	assert_gt(tops, 0)
