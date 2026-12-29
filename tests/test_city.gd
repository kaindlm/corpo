extends AppTest
## The city: which buildings a district gets, what its state changes, and dropping detail.


func _district(index: int, level := 1, income := 1) -> District:
	var made := District.new()
	made.index = index
	made.level = level
	made.income_level = income
	return made


func test_the_look_follows_the_income_level() -> void:
	assert_eq(BlockLooks.BY_INCOME.size(), Rules.INCOME_LEVELS.size())
	for income in Rules.INCOME_LEVELS.size():
		var level := BlockLooks.level_for(_district(0, 1, income))
		assert_eq(
			level.replace("_", "-"),
			Rules.INCOME_LEVELS[income].to_lower().trim_suffix(" income"),
			"the levels are in the same order"
		)
		assert_has(BlockLooks.SKINS[level], BlockLooks.look_for(_district(0, 1, income)))


func test_an_upgrade_and_the_next_district_look_different() -> void:
	var first := BlockLooks.look_for(_district(3))
	assert_ne(BlockLooks.look_for(_district(3, 2)), first)
	assert_ne(BlockLooks.look_for(_district(4)), first)


func test_every_corp_and_level_has_ads() -> void:
	for corp: String in Rules.CORPS:
		assert_true(ResourceLoader.exists(CitySurfaces.ADS % CitySurfaces.CORP_ADS[corp]))
	for level: String in BlockLooks.LEVELS:
		assert_true(ResourceLoader.exists(CitySurfaces.ADS % level))


func test_districts_show_vacant_lots_protests_and_blackouts() -> void:
	_start()
	var state := _main.state
	state.districts[0].industry = ""
	state.districts[1].anger = Rules.PROTEST
	state.districts[1].industry = "clinic"
	state.districts[2].anger = Rules.STRIKE
	state.districts[2].industry = "clinic"
	state.districts[3].anger = 0
	state.districts[3].industry = "clinic"
	_main.refresh()
	var views := _main.city._districts
	for home in views[0].homes:
		assert_true(home.visible)
		assert_eq(home.look(), "")
	assert_false(views[0].has_police())
	assert_true(views[1].has_police())
	assert_eq(views[1].lit(), 1.0)
	assert_eq(views[2].lit(), DistrictView.STRIKE_LIGHT)
	assert_false(views[3].has_police())
	state.districts[1].anger = 0
	_main.refresh()
	assert_false(views[1].has_police())


func test_a_smooth_phone_keeps_all_detail() -> void:
	var guard := DetailGuard.new()
	for i in 1200:
		assert_false(guard.read(1 / 60.0) and true)
	assert_eq(guard.step, 0)


func test_a_slow_phone_drops_detail_step_by_step() -> void:
	var guard := DetailGuard.new()
	var drops := 0
	for i in 1200:
		drops += int(guard.read(1 / 20.0))
	assert_eq(drops, DetailGuard.STEPS)
	assert_eq(guard.step, DetailGuard.STEPS)


func test_dropping_detail_hides_the_surroundings_but_no_district() -> void:
	_start()
	_main.city.drop_detail(2)
	assert_false(_main.city._around[0].visible)
	assert_true(_main.city._districts[0].is_visible_in_tree())
	assert_true(_main.city._street.is_visible_in_tree(), "traffic shows the state of the game")
