extends AppTest
## Checks that icons say what they are and keep their own colors.


func test_pictures_keep_their_colors_and_signs_take_the_color_of_the_text() -> void:
	Look.use_corp("lagoon")
	assert_eq(Icons.tint(Look.icon("science"), Look.me), Color.WHITE)
	assert_eq(Icons.tint(Look.icon("science"), Look.quiet), Icons.DIMMED)
	assert_eq(Icons.tint(Look.icon("close"), Look.me), Look.me)


func test_the_flame_grows_when_people_strike() -> void:
	assert_eq(Icons.anger(Rules.PROTEST), "anger")
	assert_eq(Icons.anger(Rules.STRIKE - 1), "anger")
	assert_eq(Icons.anger(Rules.STRIKE), "rage")


func test_the_buttons_on_the_map_have_names() -> void:
	_start()
	var names: Array[String] = []
	for tab in _main._hud._tabs.get_children():
		names.append(tab.find_children("*", "Label", true, false)[0].text)
	assert_eq(names, ["Research", "Rival", "Mercs", "Election"] as Array[String])
