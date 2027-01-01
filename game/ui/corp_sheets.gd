class_name CorpSheets
extends RefCounted
## Fills a full screen with research, the rival or the menu.

const TECH_ICONS := {
	"billing": "bill",
	"sedatives": "pill",
	"concrete": "wall",
	"apologies": "flowers",
	"scabs": "robot",
}


static func research(sheet: Sheet, state: GameState, act: Callable) -> void:
	var player := state.player()
	var made: int = Economy.production(state, player).science
	var stock := "Pays for projects when they start. You make %d a quarter." % made
	sheet.heading("Research", [Fact.new("science", str(player.science), "Science", stock)])
	sheet.split()
	for tech: String in Rules.TECHS:
		if tech == Rules.TECHS.keys()[ceili(Rules.TECHS.size() / 2.0)]:
			sheet.next_column()
		var rule: Dictionary = Rules.TECHS[tech]
		var owned := player.has_tech(tech)
		var running := player.researching == tech
		var can := Actions.can_research(player, tech)
		var about: String = rule.effect
		if owned:
			about += " You own this."
		elif running:
			about += " You are working on it."
		elif not can:
			about += " Another project is running."
		var row := (
			ActionRow
			. listed(
				Fact.new(TECH_ICONS[tech], "", rule.name, about),
				act.bind(Actions.research.bind(player, tech), false),
				[tech_fact(tech, Look.text if can or running else Look.quiet)],
				"",
				not can
			)
			. refuse(Refusals.research(player, tech))
		)
		var color := Look.me if can or running else Look.quiet
		var end := Look.row(8)
		end.custom_minimum_size.x = 92
		end.alignment = BoxContainer.ALIGNMENT_END
		end.add_child(
			Look.picture("check" if owned else "time" if running else "science", color, 32)
		)
		if not owned:
			var need := str(rule.science)
			if running:
				need = str(player.research_left)
			end.add_child(Look.label(need, Look.BODY, color, Look.DISPLAY))
		row.content.add_child(end)
		sheet.add(row)


## What a project does, as an icon and a figure.
static func tech_fact(tech: String, color := Look.text) -> Fact:
	var parts := {
		"billing": ["coin", Look.percent(Rules.BILLING_BONUS), "Income"],
		"sedatives": ["anger", Look.change(-Rules.SEDATIVES_CALM), "Anger"],
		"concrete": ["up", Look.percent(Rules.CONCRETE_DISCOUNT - 1), "Upgrade cost"],
		"apologies": ["anger", Look.change(-Rules.APOLOGY_EXTRA), "Apology campaigns"],
		"scabs": ["strike", "%d%%" % roundi(Rules.SCABS_INCOME * 100), "Income on strike"],
	}
	var part: Array = parts[tech]
	return Fact.new(part[0], part[1], part[2], Rules.TECHS[tech].effect, color)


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
	var steal := "Take a finished project you lack. You can run one scheme a quarter."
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
				Fact.new("thief", "", "Steal research", steal),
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
	var truce := "They get the money, and nobody schemes. It counts as your scheme this quarter."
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
