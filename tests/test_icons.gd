extends AppTest
## Checks that icons follow the interface and that the buttons on the map have names.


func test_icons_take_the_corp_color_and_keep_warnings() -> void:
	for corp: String in Look.CORP_COLORS:
		Look.use_corp(corp)
		var icon := Look.icon("science")
		assert_eq(Icons.tint(icon, Look.text), Look.CORP_COLORS[corp])
		assert_eq(Icons.tint(icon, Look.WARNING), Look.WARNING)
		assert_eq(Icons.tint(icon, Look.quiet), Look.quiet)
		assert_eq(Icons.tint(Look.icon("close"), Look.text), Look.text)


func test_anger_only_warns_once_people_protest() -> void:
	Look.use_corp("lagoon")
	assert_eq(Icons.anger_tint(Rules.PROTEST - 1), Look.me)
	assert_eq(Icons.anger_tint(Rules.PROTEST), Look.WARNING)
	assert_eq(Icons.anger_tint(Rules.STRIKE), Look.DANGER)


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
