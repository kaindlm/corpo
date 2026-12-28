class_name CorpSheets
extends RefCounted
## Fills a sheet with research, the rival or the menu.

const TECH_ICONS := {
	"billing": "bill",
	"sedatives": "pill",
	"concrete": "wall",
	"apologies": "horn",
	"scabs": "robot",
}


static func research(sheet: Sheet, state: GameState, act: Callable) -> void:
	var player := state.player()
	var turns := player.research_left if player.researching else Rules.RESEARCH_TURNS
	var note := "You can run one project at a time, and each takes %d quarters." % turns
	if player.researching:
		note = "%s is ready in this many quarters." % Rules.TECHS[player.researching].name
	sheet.heading("Research", [Fact.new("clock", str(turns), "Research time", note)])
	for tech: String in Rules.TECHS:
		var rule: Dictionary = Rules.TECHS[tech]
		var owned := player.has_tech(tech)
		var running := player.researching == tech
		var can := Actions.can_research(player, tech)
		var about: String = rule.effect
		if owned:
			about += " You own this."
		elif running:
			about += " You are working on it."
		elif player.researching:
			about += " Another project is running."
		elif not can:
			about += " You can't afford it yet."
		var row := ActionRow.listed(
			Fact.new(TECH_ICONS[tech], "", rule.name, about),
			act.bind(Actions.research.bind(player, tech), false),
			[tech_fact(tech, Look.text if can or running else Look.quiet)],
			"" if owned or running else Look.money(rule.cost),
			not can
		)
		if owned or running:
			var color := Look.quiet if owned else Look.me
			var status := Look.picture("check" if owned else "clock", color)
			status.custom_minimum_size.x = 92
			row.content.add_child(status)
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
	sheet.heading(state.rival().title(), [], true, Look.them)
	var bars := Look.column(0)
	for pair in PairedBars.all(state, true):
		bars.add_child(pair)
	sheet.add(bars)
	var blocked := DistrictSheet.scheme_block(state)
	var steal := "Take a finished project you lack. You can run one scheme a quarter."
	if blocked:
		steal = blocked
	elif Actions.stealable(state, player).is_empty():
		steal = "They have nothing you lack."
	elif player.cash < Rules.STEAL_COST:
		steal = "You can't afford it yet."
	var caught := "Anger rises by this much in all your districts."
	sheet.add(
		ActionRow.listed(
			Fact.new("key", "", "Steal research", steal),
			act.bind(Actions.steal.bind(state, player), false),
			[
				Fact.new(
					"dice",
					"%d%%" % roundi(Rules.STEAL_CHANCE * 100),
					"Chance",
					"How often it works."
				),
				Fact.new("eye", Look.change(Rules.CAUGHT_ANGER), "If caught", caught, Look.WARNING)
			],
			Look.money(Rules.STEAL_COST),
			not Actions.can_steal(state, player)
		)
	)
	var truce := "They get the money, and nobody schemes. It counts as your scheme this quarter."
	if blocked:
		truce = blocked
	elif player.cash < Rules.TRUCE_COST:
		truce = "You can't afford it yet."
	sheet.add(
		ActionRow.listed(
			Fact.new("flag", "", "Buy a truce", truce),
			act.bind(Actions.make_truce.bind(state, player), false),
			[Fact.new("clock", str(Rules.TRUCE_TURNS), "Length", "Quarters the truce lasts.")],
			Look.money(Rules.TRUCE_COST),
			not Actions.can_scheme(state, player, Rules.TRUCE_COST)
		)
	)


static func menu(sheet: Sheet, toggle_music: Callable, new_game: Callable) -> void:
	sheet.heading("Menu")
	var state := "On" if SaveFile.is_music_on() else "Off"
	var music := Fact.new("music", "", "Music", "Turns the music on or off.")
	sheet.add(ActionRow.listed(music, toggle_music, [], state))
	var again := Fact.new("restart", "", "Start a new game", "This deletes the game you are in.")
	sheet.add(ActionRow.listed(again, new_game, [], ""))
