extends GutTest

const EFFECTS: Array[String] = ["Shadows", "Rain"]
## The most triangles that the zoomed-out version of a block may have.
const FAR_TRIANGLES := 60000


func _run(speed: Callable) -> EffectMeter:
	var meter := EffectMeter.new(EFFECTS)
	for i in 50:
		if meter.finished:
			break
		meter.read(speed.call(meter.blocks, meter.turned_off))
	return meter


func test_a_fast_phone_compares_effects_on_the_most_blocks() -> void:
	var meter := _run(func(_blocks: int, _off: Array) -> float: return 60.0)
	assert_true(meter.finished)
	assert_eq(meter.blocks, 25)
	assert_eq(meter.results.size(), EffectMeter.BLOCKS.size() + EFFECTS.size() + 1)


func test_stops_adding_blocks_once_it_is_slow() -> void:
	var meter := _run(
		func(blocks: int, off: Array) -> float: return 200.0 / blocks + 10.0 * off.size()
	)
	assert_eq(
		meter.results,
		(
			[
				"1 block: 200",
				"4 blocks: 50",
				"9 blocks: 22",
				"Shadows off: 32",
				"Rain off: 32",
				"All effects off: 42"
			]
			as Array[String]
		)
	)


func test_turns_everything_back_on_at_the_end() -> void:
	var meter := _run(func(_blocks: int, _off: Array) -> float: return 20.0)
	assert_eq(meter.turned_off.size(), 0)


func test_the_app_opens_and_starts_testing() -> void:
	var app: GrittyTest = load("res://game/prototypes/gritty_block/gritty_test.tscn").instantiate()
	add_child_autofree(app)
	await wait_process_frames(3)
	assert_true(app.is_testing())
	for button: Button in app.find_child("Controls").get_children():
		assert_ne(button.text, "")


func test_only_the_asked_number_of_blocks_shows() -> void:
	var block := GrittyBlock.new()
	var camera := Camera3D.new()
	add_child_autofree(camera)
	add_child_autofree(block)
	block.build(camera)
	block.show_blocks(4)
	var copies := block.find_children("*", "Node3D", true, false).filter(
		func(node: Node) -> bool: return node.is_in_group("block_copy") and node.visible
	)
	assert_eq(copies.size(), 4)


func test_each_copy_has_its_own_place() -> void:
	var seen := {}
	for place in GrittyBlock.PLACES:
		assert_between(maxi(absi(place.x), absi(place.y)), 0, 2)
		seen[place] = true
	assert_eq(seen.size(), 25)
	assert_eq(EffectMeter.BLOCKS.max(), 25)


func test_every_income_level_loads() -> void:
	for level: String in GrittyBlock.LEVELS:
		assert_gt(_triangles_in(level), 50000, level)


func test_every_look_loads_with_a_simpler_version() -> void:
	for level: String in GrittyBlock.LEVELS:
		var looks: Array = GrittyBlock.SKINS[level]
		assert_eq(looks.size(), 5, level)
		assert_eq(looks[0], level)
		for look: String in looks:
			var near := _count("%s_solid.res" % look)
			var far := _count("%s_far.res" % look)
			assert_between(near, 15000, 130000, look)
			assert_gt(far, 4000, look)
			assert_lt(far, mini(near, FAR_TRIANGLES), look)


func test_blocks_around_the_middle_have_other_looks() -> void:
	var block := GrittyBlock.new()
	block.level = "middle"
	block.skin = 3
	assert_eq(block.look_of(0), "tram_plaza")
	assert_eq(block.look_of(1), "townhouses")
	assert_eq(block.look_of(2), "middle")
	block.free()


func test_only_the_first_low_look_can_burn() -> void:
	var block := GrittyBlock.new()
	var camera := Camera3D.new()
	add_child_autofree(camera)
	add_child_autofree(block)
	block.level = "low"
	block.skin = 1
	block.build(camera)
	for i in 3:
		assert_ne(block.street.event, "fire")
		block.street.next_event()


func _count(file: String) -> int:
	var mesh: ArrayMesh = load("res://game/prototypes/gritty_block/levels/" + file)
	var total := 0
	for i in mesh.get_surface_count():
		total += int(mesh.surface_get_array_index_len(i) / 3.0)
	return total


func test_every_company_building_loads() -> void:
	for company in GrittyBlock.COMPANIES:
		assert_between(_triangles_in(company), 10000, 45000, company)


func test_each_level_has_its_own_street_events() -> void:
	for level: String in GrittyBlock.LEVELS:
		var street := _street_in(level)
		var expected: Array = StreetLife.LEVELS[level].events
		for title: String in expected:
			assert_eq(street.event, title, level)
			street.next_event()
		assert_eq(street.event, expected[0], "%s goes back to its first event" % level)


func test_the_crowd_grows_with_the_blocks() -> void:
	var street := _street_in("low")
	street.show_blocks(1)
	var one := street.people()
	street.show_blocks(9)
	assert_eq(one, StreetLife.LEVELS.low.people)
	assert_eq(street.people(), one * 9)


func test_company_lots_have_no_street_life() -> void:
	assert_null(_street_in(GrittyBlock.COMPANIES[0]))


func _street_in(which: String) -> StreetLife:
	var block := GrittyBlock.new()
	var camera := Camera3D.new()
	add_child_autofree(camera)
	add_child_autofree(block)
	block.level = which
	block.build(camera)
	return block.street


func _triangles_in(which: String) -> int:
	var block := GrittyBlock.new()
	var camera := Camera3D.new()
	add_child(camera)
	add_child(block)
	block.level = which
	block.build(camera)
	var count := block.triangles()
	block.free()
	camera.free()
	return count
