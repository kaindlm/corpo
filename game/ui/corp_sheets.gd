class_name CorpSheets
extends RefCounted
## Fills a sheet with research, the rival or the menu.


static func research(sheet: Sheet, state: GameState, act: Callable) -> void:
	var player := state.player()
	sheet.heading("Research")
	if player.researching:
		var tech: Dictionary = Rules.TECHS[player.researching]
		var left := player.research_left
		var when := "next quarter" if left == 1 else "in %d quarters" % left
		sheet.text("%s will be ready %s." % [tech.name, when])
	else:
		sheet.text("Pick one project. Each takes %d quarters." % Rules.RESEARCH_TURNS)
	for tech: String in Rules.TECHS:
		var figure := Look.money(Rules.TECHS[tech].cost)
		if player.has_tech(tech):
			figure = "Owned"
		elif player.researching == tech:
			figure = "In progress"
		var choice := Look.choice(
			Rules.TECHS[tech].name,
			figure,
			Rules.TECHS[tech].effect,
			act.bind(Actions.research.bind(player, tech), false)
		)
		choice.disabled = not Actions.can_research(player, tech)
		sheet.add(choice)


static func rival(sheet: Sheet, state: GameState, act: Callable) -> void:
	var player := state.player()
	var other := state.rival()
	sheet.heading(other.title())
	var rows := [["", "You", "Them"]]
	rows.append(["Value", _value(state, player), _value(state, other)])
	rows.append(
		[
			"Income a quarter",
			Look.money(Economy.corp_income(state, player)),
			Look.money(Economy.corp_income(state, other))
		]
	)
	rows.append(["Cash", Look.money(player.cash), Look.money(other.cash)])
	rows.append(
		[
			"Districts, %d to win" % Rules.DISTRICTS_TO_WIN,
			state.owned_by(player).size(),
			state.owned_by(other).size()
		]
	)
	rows.append(["Finished research", player.techs.size(), other.techs.size()])
	sheet.table(rows)
	sheet.text("One scheme a quarter. To stir up trouble or force a sale, tap their district.")
	var reason := DistrictSheet.scheme_block(state)
	var detail := (
		"%d%% chance of a finished project you lack. If caught, +%d anger in all your districts"
		% [Rules.STEAL_CHANCE * 100, Rules.CAUGHT_ANGER]
	)
	if reason:
		detail = reason
	elif Actions.stealable(state, player).is_empty():
		detail = "They have nothing you lack"
	var steal := Look.choice(
		"Steal research",
		Look.money(Rules.STEAL_COST),
		detail,
		act.bind(Actions.steal.bind(state, player), false)
	)
	steal.disabled = not Actions.can_steal(state, player)
	sheet.add(steal)
	var truce_detail := reason
	if not reason:
		truce_detail = "They get the money, and nobody schemes for %d quarters" % Rules.TRUCE_TURNS
	var truce := Look.choice(
		"Buy a truce",
		Look.money(Rules.TRUCE_COST),
		truce_detail,
		act.bind(Actions.make_truce.bind(state, player), false)
	)
	truce.disabled = not Actions.can_scheme(state, player, Rules.TRUCE_COST)
	sheet.add(truce)


static func menu(sheet: Sheet, toggle_music: Callable, new_game: Callable) -> void:
	sheet.heading("Menu")
	var state := "On" if SaveFile.is_music_on() else "Off"
	sheet.add(Look.choice("Music", state, "", toggle_music))
	sheet.add(Look.choice("Start a new game", "", "Deletes this one", new_game))


static func _value(state: GameState, corp: Corp) -> String:
	return Look.money(Economy.corp_value(state, corp))
