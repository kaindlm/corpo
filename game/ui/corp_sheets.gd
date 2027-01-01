class_name CorpSheets
extends RefCounted
## Fills a full screen with the rival or the menu, and makes the icon of a project.


## A research project as an icon that explains it.
static func tech_fact(tech: String, color := Look.text) -> Fact:
	var rule: Dictionary = Trees.PROJECTS[tech]
	return Fact.new(rule.icon, "", rule.name, rule.effect, color)


static func rival(sheet: Sheet, state: GameState, act: Callable) -> void:
	var player := state.player()
	sheet.heading(state.rival().title(), [], Look.them)
	var bars := GridContainer.new()
	bars.columns = 3
	bars.add_theme_constant_override("h_separation", 60)
	bars.add_theme_constant_override("v_separation", 24)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair in PairedBars.all(state, true):
		bars.add_child(pair)
	sheet.add(bars)
	sheet.add(Look.gap(0)).custom_minimum_size.y = 24
	sheet.split()
	var blocked := DistrictSheet.scheme_block(state)
	var steal := "Brings home a finished project that you lack. You can run one initiative a quarter."
	if blocked:
		steal = blocked
	elif Schemes.stealable(state, player).is_empty():
		steal = "They have nothing you lack."
	elif player.cash < Rules.STEAL_COST:
		steal = "You can't afford it yet."
	var caught := "Anger rises by this much in all your districts."
	sheet.add(
		(
			ActionRow
			. listed(
				Fact.new("thief", "", "Borrow research", steal),
				act.bind(Schemes.steal.bind(state, player), false),
				[
					Fact.new(
						"dice",
						"%d%%" % roundi(Economy.steal_odds(state, player) * 100),
						"Chance",
						"How often it works."
					),
					Fact.new(
						"siren", Look.change(Rules.CAUGHT_ANGER), "If caught", caught, Look.WARNING
					)
				],
				Look.money(Rules.STEAL_COST),
				not Schemes.can_steal(state, player)
			)
			. refuse(Refusals.steal(state, player))
		)
	)
	sheet.next_column()
	var truce := "Neither side runs initiatives. It counts as yours this quarter."
	if blocked:
		truce = blocked
	elif state.is_at_war():
		truce = "It's too late for that during a war."
	elif player.cash < Rules.TRUCE_COST:
		truce = "You can't afford it yet."
	sheet.add(
		(
			ActionRow
			. listed(
				Fact.new("truce", "", "Buy a truce", truce),
				act.bind(Schemes.make_truce.bind(state, player), false),
				[
					Fact.new(
						"calendar", str(Rules.TRUCE_TURNS), "Length", "Quarters the truce lasts."
					)
				],
				Look.money(Rules.TRUCE_COST),
				not Schemes.can_make_truce(state, player)
			)
			. refuse(Refusals.truce(state, player))
		)
	)


static func menu(
	sheet: Sheet,
	toggle_music: Callable,
	toggle_voice: Callable,
	toggle_walkthrough: Callable,
	new_game: Callable
) -> void:
	sheet.heading("Menu")
	sheet.split()
	var state := "On" if SaveFile.is_music_on() else "Off"
	var music := Fact.new("music", "", "Music", "Turns the music on or off.")
	sheet.add(ActionRow.listed(music, toggle_music, [], state))
	var voice := "On" if SaveFile.is_voice_on() else "Off"
	var speech := Fact.new("talk", "", "Voice", "The advisor says her lines out loud.")
	sheet.add(ActionRow.listed(speech, toggle_voice, [], voice))
	var tour := "On" if SaveFile.is_walkthrough_on() else "Off"
	var about := "The advisor shows you around in a new game. Turning it off stops it right away."
	var talk := Fact.new("talk", "", "Walkthrough", about)
	sheet.add(ActionRow.listed(talk, toggle_walkthrough, [], tour))
	sheet.next_column()
	var again := Fact.new("restart", "", "Start a new game", "This deletes the game you are in.")
	sheet.add(ActionRow.listed(again, new_game, [], ""))
