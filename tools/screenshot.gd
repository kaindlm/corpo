extends SceneTree
## Renders the screens in _screens to build/screens/<name>.png. After --, a part such as 1/3 renders
## every third screen, starting at the first. Names after it limit it to those screens.

const OUTPUT := "res://build/screens/"
const SAVE := "user://screenshot.save"
## Lets the map finish sliding.
const FRAMES := 40
const DRAWN_FRAMES := 3
## About what the camera hole of a Galaxy S23 takes.
const NOTCH := 60.0

var _save := SAVE
## The function that sets up each screen. Add new screens here.
var _screens := {
	"start": func(_main: Main) -> void: pass,
	"saved": _open_saved_start,
	"city": func(main: Main) -> void: main.close_sheet(),
	"alert": _open_news,
	"decision": _open_decision,
	"results": _open_results,
	"district": func(main: Main) -> void: main.open_district(8),
	"details": _open_details,
	"upgrades": _open_upgrades,
	"upgrades_branch": _open_upgrades.bind(7, "stacks 4"),
	"upgrades_choice": _open_upgrades.bind(5, "staff 2", 1),
	"upgrades_work": _open_work,
	"offer": _open_offer,
	"community": _open_community,
	"lot": func(main: Main) -> void: main.open_district(6),
	"rival_district": func(main: Main) -> void: main.open_district(0),
	"research": func(main: Main) -> void: main.open_research(),
	"research_bridge": _open_bridge_research,
	"for_sale": func(main: Main) -> void: main.open_district(4),
	"menu": func(main: Main) -> void: main.open_menu(),
	"note": _open_note,
	"leader": _open_leader,
	"captain": _open_captain,
	"building": _open_building,
	"bridge": _open_bridge,
	"mercs": _open_mercs,
	"war": _open_war,
	"election": _open_election,
	"close": _open_close_up,
	"advisor": _open_advisor,
	"walkthrough_goal": _open_lesson.bind("goal", 1),
	"walkthrough_map": _open_lesson.bind("for_sale", 1),
	"walkthrough_price": _open_lesson.bind("price", 1),
	"walkthrough_buy": _open_lesson.bind("buy", 1),
	"walkthrough_figures": _open_lesson.bind("figures", 1),
	"walkthrough_mercs": _open_lesson.bind("mercs", 4),
	"rival": func(main: Main) -> void: main.open_rival(),
	"end": _end_game,
}


func _init() -> void:
	_capture_all()


func _capture_all() -> void:
	await process_frame
	var arguments := OS.get_cmdline_user_args()
	var part: PackedStringArray = (arguments[0] if arguments else "1/1").split("/")
	SaveFile.settings = "user://screenshot_settings.cfg"
	SaveFile.set_walkthrough_on(true)
	var names := _screens.keys()
	if arguments.size() > 1:
		names = Array(arguments.slice(1))
	_save += part[0]
	# Skips drawing while a screen is set up and the map slides, which saves most of the time.
	# Needs --fixed-fps, and must go if the game gets GPU particles.
	RenderingServer.render_loop_enabled = false
	while not CitySurfaces.is_ready():
		await process_frame
	for i in range(int(part[0]) - 1, names.size(), int(part[1])):
		var screen_name: String = names[i]
		SaveFile.delete_game(_save)
		var main: Main = load("res://game/main.tscn").instantiate()
		main.save_path = _save
		main.notch = NOTCH
		root.add_child(main)
		if screen_name not in ["start", "saved"]:
			main.play(_busy_city())
		await _screens[screen_name].call(main)
		for frame in FRAMES:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for frame in DRAWN_FRAMES:
			await process_frame
		RenderingServer.render_loop_enabled = false
		var path := OUTPUT + screen_name + ".png"
		if root.get_texture().get_image().save_png(path) != OK:
			printerr("Could not save " + path)
			quit(1)
			return
		main.free()
		SaveFile.delete_game(_save)
	quit()


func _open_close_up(main: Main) -> void:
	main.close_sheet()
	main.city.camera.size = 60


## Halfway through a line, after tapping an upgrade without the materials for it.
func _open_advisor(main: Main) -> void:
	main.state.player().materials = 0
	main.state.player().cash = 200
	_open_upgrades(main, 5)
	for i in 4:
		await process_frame
	_cell(main, "Upgrade").explain()
	while not main._advisor.visible:
		await process_frame
	main._advisor._seconds = 1.7
	main._advisor._process(0.0)
	main._advisor.set_process(false)


## A game in its middle, with every kind of owner, mood and level on the map.
func _busy_city() -> GameState:
	var state := GameState.start("lagoon", 1)
	state.turn = 9
	state.player().cash = 84
	state.player().techs.append_array(["concrete", "profiles"])
	state.rival().cash = 41
	state.rival().techs.append_array(["profiles", "billing", "concrete"])
	var changes := {
		1: [GameState.RIVAL, "power", 2, 1, 31],
		2: [GameState.RIVAL, "security", 1, 2, 40],
		5: [GameState.PLAYER, "housing", 2, 2, 57],
		7: [GameState.PLAYER, "housing", 3, 1, 34],
		8: [GameState.PLAYER, "media", 2, 2, 44],
		0: [GameState.RIVAL, "factory", 2, 3, 78],
	}
	for index: int in changes:
		var district := state.districts[index]
		district.owner = changes[index][0]
		district.industry = changes[index][1]
		district.appoint_leader()
		district.level = changes[index][2]
		district.tier = changes[index][3]
		district.anger = changes[index][4]
		if district.level >= Trees.FORK_LEVEL:
			district.branch = Trees.BRANCHES[district.industry].keys()[0]
		district.population = Economy.homes(district) * 4 / 5
	state.player().science = 7
	state.player().researching = "billing"
	state.districts[8].drift = -3
	state.player().research_left = 2
	state.districts[7].building = 1
	state.districts[8].leader.experience = 11
	state.districts[8].leader.learn("corners")
	var lines: Array[Dictionary] = [
		Recap.done(GameState.PLAYER, "level", state.districts[8].title(), "Level 2", 8),
		Recap.rank_up(state.districts[8].leader, 8),
		Recap.done(GameState.RIVAL, "level", state.districts[0].title(), "Level 2", 0),
		Recap.board(state, true, 102, 85),
		Recap.income_level(state.districts[8], 1),
	]
	lines.append_array(Recap.warnings(state))
	state.recap = Recap.write(state, lines, [0, 21, 14, 0, 0, 12, 0, 16, 12])
	state.recap.facts = Recap.totals(state)
	state.alerts = [state.recap]
	return state


func _open_news(main: Main) -> void:
	main.play(GameState.start("lagoon", 1))


func _open_results(main: Main) -> void:
	main.state.alerts = main.state.alerts.slice(0, 1)
	main.open_next_alert()


## The upgrade tree of a district, with one building selected.
func _open_upgrades(main: Main, index := 8, node := "", level := 0) -> void:
	var district := main.state.districts[index]
	if level:
		district.level = level
		district.branch = ""
		main.state.player().cash = 120
		main.state.player().materials = 20
	main.open_district(index)
	main.open_tree()
	if node:
		var view: TreeView = main._sheet.find_children("*", "TreeView", true, false)[0]
		view.chosen.emit(node)


func _open_work(main: Main) -> void:
	main.state.districts[5].building = 1
	_open_upgrades(main, 5)


func _open_bridge_research(main: Main) -> void:
	_open_bridge(main)
	main.open_research("infantry")


func _open_details(main: Main) -> void:
	main.open_district(8)
	main.open_details()


## An offer, after tapping it on the strip.
func _open_offer(main: Main) -> void:
	main.state.player().cash = 184
	main.refresh()
	main.open_district(4)
	for i in 4:
		await process_frame
	_cell(main, "Buy the district").button.pressed.emit()


func _open_community(main: Main) -> void:
	main.state.player().cash = 184
	main.state.districts[8].anger = 64
	main.open_district(8)
	main.open_community()


func _cell(main: Main, title: String) -> ActionRow:
	for row: ActionRow in main.find_children("*", "ActionRow", true, false):
		if row.title == title and row.is_visible_in_tree():
			return row
	return null


func _open_note(main: Main) -> void:
	_open_details(main)
	for i in 4:
		await process_frame
	var facts := main.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b is Fact and b.title == "Anger" and b.text
	)
	facts[0].pressed.emit()


func _open_leader(main: Main) -> void:
	main.open_district(8)
	main.open_leader()


func _open_captain(main: Main) -> void:
	_open_mercs(main)
	main.open_captain()


func _open_building(main: Main) -> void:
	main.open_district(7)


func _open_bridge(main: Main) -> void:
	main.play(GameState.start("bridge", 1))
	main.open_district(8)


func _open_mercs(main: Main) -> void:
	main.state.player().team_level = 2
	main.state.rival().team_level = 1
	main.state.player().captain = Leader.appoint("captain", 0)
	main.state.player().captain.experience = 5
	main.open_mercs()


func _open_war(main: Main) -> void:
	main.state.war = {
		"attacker": GameState.RIVAL, "aim": "district", "target": 5, "score": -24.0, "turns": 2
	}
	_open_mercs(main)


func _open_election(main: Main) -> void:
	main.state.city_hall = GameState.RIVAL
	main.state.landslides = [1, 0]
	main.state.player().influence = 14
	main.refresh()
	main.open_election()


func _open_decision(main: Main) -> void:
	var event: Dictionary = Events.DECK[4]
	main.state.alerts = [Events.write(main.state, event, main.state.districts[5])]
	main.refresh()
	main.open_next_alert()


func _end_game(main: Main) -> void:
	main.state.result = {
		"won": true, "reason": "You own 7 of 9 districts. City hall has asked for a job."
	}
	main.refresh()
	main.open_next_alert()


func _open_saved_start(main: Main) -> void:
	main._new_screen().show_start(true, main.start_game, func() -> void: pass)


func _open_lesson(main: Main, step: String, turn: int) -> void:
	main.play(GameState.start("lagoon", 1))
	main.state.turn = turn
	if step != "goal":
		main.state.alerts.clear()
	main.state.lessons.assign([step])
	main.refresh()
	if step == "price":
		main.open_district(8)
	elif step == "buy":
		main.open_district(4)
	elif step == "goal":
		main.open_next_alert()
	else:
		main.close_sheet()
	while not main._advisor.visible:
		await process_frame
	main._advisor._seconds = 3.0
