extends AppTest
## What the map shows of the rules: main buildings, traffic, trucks, drones, blimps and smoke.


## A city with only vacant lots, which the tests then fill.
func _empty_state() -> GameState:
	var state := GameState.start("lagoon", 1)
	for district in state.districts:
		district.owner = District.NOBODY
		district.industry = ""
		district.level = 1
		district.anger = 0
		district.campaigned = false
	return state


func _give(state: GameState, index: int, industry: String, owner := 0, level := 1) -> District:
	var district := state.districts[index]
	district.industry = industry
	district.owner = owner
	district.level = level
	return district


func test_every_industry_but_housing_has_a_main_building() -> void:
	for industry: String in Rules.INDUSTRIES:
		assert_eq(industry not in MainBuilding.MODELS, industry == "housing", industry)
	for model: String in MainBuilding.MODELS.values():
		for part: String in ["solid", "far", "paving"]:
			var path := "%s%s_%s.res" % [MainBuilding.FOLDER, model, part]
			assert_true(ResourceLoader.exists(path), path)
		if model not in MainBuilding.WITHOUT_ADS:
			assert_true(ResourceLoader.exists(CitySurfaces.BUILDING_ADS % model), model)


func test_a_main_building_grows_with_its_district() -> void:
	_start()
	var state := _main.state
	var view := _main.city._districts[3]
	_give(state, 3, "factory")
	_main.refresh()
	assert_eq(view.main_building.model(), "factory")
	assert_false(view.homes[DistrictView.FRONT].visible, "it has the front block to itself")
	var small := view.main_building.height()
	state.districts[3].level = 3
	_main.refresh()
	assert_gt(view.main_building.height(), small)
	state.districts[3].industry = "housing"
	_main.refresh()
	assert_false(view.main_building.visible)
	assert_true(view.homes[DistrictView.FRONT].visible)


func test_the_middle_of_every_district_belongs_to_it_and_avenues_run_between() -> void:
	for i in Rules.DISTRICTS:
		assert_eq(CityLayout.district_at(CityLayout.middle(i)), i)
	for path_end in range(1, Rules.DISTRICTS):
		var path := CityLayout.route(0, path_end, StreetTraffic.TRUCK_LANE)
		for i in path.size() - 1:
			var step := path[i + 1] - path[i]
			assert_true(is_zero_approx(step.x) or is_zero_approx(step.z), "trucks follow streets")


func test_more_income_brings_more_cars_and_a_strike_empties_the_street() -> void:
	var state := _empty_state()
	assert_eq(StreetTraffic.cars_for(state, state.districts[4]), StreetTraffic.FEWEST_CARS)
	var district := _give(state, 4, "media")
	var few := StreetTraffic.cars_for(state, district)
	district.level = 3
	assert_gt(StreetTraffic.cars_for(state, district), few)
	assert_lte(StreetTraffic.cars_for(state, district), StreetTraffic.MOST_CARS)
	district.anger = Rules.STRIKE
	assert_eq(StreetTraffic.cars_for(state, district), StreetTraffic.FEWEST_CARS)


func test_trucks_run_from_a_working_factory_to_its_corps_other_districts() -> void:
	var state := _empty_state()
	var street := StreetTraffic.new()
	add_child_autofree(street)
	var factory := _give(state, 0, "factory")
	street.show_state(state)
	assert_eq(street.trucks(), 0, "there is nowhere to go")
	_give(state, 8, "clinic", 1)
	street.show_state(state)
	assert_eq(street.trucks(), 0, "the rival gets none")
	_give(state, 2, "clinic")
	street.show_state(state)
	var some := street.trucks()
	assert_gt(some, 0)
	factory.level = 3
	street.show_state(state)
	assert_gt(street.trucks(), some)
	factory.anger = Rules.STRIKE
	street.show_state(state)
	assert_eq(street.trucks(), 0)


func test_clinics_send_couriers_and_security_sends_patrols() -> void:
	_start()
	var state := _empty_state()
	var air := _main.city._air
	air.show_state(state)
	assert_eq(air.drones(), 0)
	var clinic := _give(state, 0, "clinic")
	_give(state, 8, "housing")
	air.show_state(state)
	assert_gt(air.drones(), 0)
	clinic.anger = Rules.STRIKE
	air.show_state(state)
	assert_eq(air.drones(), 0)
	_give(state, 4, "security", 1)
	air.show_state(state)
	assert_gt(air.drones(), 0)


func test_a_blimp_goes_where_the_campaign_is() -> void:
	var state := _empty_state()
	var corp := state.corps[0]
	assert_eq(Blimp.target_for(state, corp), -1)
	_give(state, 2, "media", 0, 3)
	_give(state, 6, "housing")
	assert_eq(Blimp.target_for(state, corp), 2, "the one that earns the most")
	state.districts[6].campaigned = true
	assert_eq(Blimp.target_for(state, corp), 6)


func test_a_blimp_shows_only_while_its_corp_has_a_district() -> void:
	_start()
	var state := _empty_state()
	_give(state, 2, "media")
	_main.city._air.show_state(state)
	assert_true(_main.city._air.blimps[0].visible)
	assert_false(_main.city._air.blimps[1].visible)


func test_factories_smoke_over_their_neighbors_until_a_strike() -> void:
	_start()
	var state := _empty_state()
	var smoke := _main.city._smoke
	var factory := _give(state, 4, "factory")
	smoke.show_state(state)
	var alone := smoke.puffs()
	assert_gt(alone, 0)
	_give(state, 5, "housing")
	smoke.show_state(state)
	assert_gt(smoke.puffs(), alone)
	factory.anger = Rules.STRIKE
	smoke.show_state(state)
	assert_eq(smoke.puffs(), 0)
