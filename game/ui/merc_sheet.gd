class_name MercSheet
extends RefCounted
## Fills a full screen with the player's merc team and the war.

const PLAN_ICONS := {"press": "press", "raid": "raid", "guard": "guard"}


## "open_captain" shows the captain's skills.
static func fill(sheet: Sheet, state: GameState, act: Callable, open_captain: Callable) -> void:
	var player := state.player()
	if player.team_level == 0:
		sheet.heading("Mercs")
		sheet.split()
		sheet.add(_levels(state))
		if state.is_at_war():
			_score(sheet, state)
		sheet.next_column()
		sheet.add(_work(player) if player.training_left else _hire(player, act))
		return
	var note := "What the team costs each quarter. If you can't pay, it loses a level."
	var upkeep := Look.money(War.upkeep(player))
	sheet.heading("Mercs", [Fact.new("coin", upkeep, "Upkeep", note)])
	sheet.split()
	sheet.add(_levels(state))
	if state.is_at_war():
		_score(sheet, state)
	if player.training_left:
		sheet.add(_work(player))
	elif player.team_level < Economy.top_team_level(state, player):
		sheet.add(_train(state, act))
	if not state.is_at_war():
		sheet.add(war_row(state, "money", null, act))
		if Elections.next_turn(state.turn):
			sheet.add(war_row(state, "votes", null, act))
	sheet.next_column()
	if player.captain:
		var about := "Leads the team, and learns from each quarter and each war."
		sheet.add(SkillSheet.row(player.captain, about, open_captain))
	var plans := Look.column(8)
	for plan in Rules.PLANS:
		plans.add_child(_plan(player, plan, act))
	sheet.add(plans)


## A row that starts a war. The district sheet uses it too.
static func war_row(state: GameState, aim: String, target: District, act: Callable) -> ActionRow:
	var player := state.player()
	var about := (
		"Lasts up to %d quarters and angers every district both corps own. If you lose, you pay."
		% Rules.WAR_TURNS
	)
	var blocked := war_block(state)
	if blocked:
		about = blocked
	var name_of_it := "Fight for cash"
	var prize := Fact.new(
		"cash",
		Look.money(Rules.REPARATIONS),
		"Reparations",
		"The most the loser pays, whoever started the war."
	)
	if aim == "votes":
		name_of_it = "Fight for votes"
		var note := "Added to your share of the next election if you win the war."
		prize = Fact.new("ballot", "+%d%%" % Rules.WAR_VOTES, "Votes", note)
	elif aim == "district":
		name_of_it = "Fight for it"
		prize = Fact.new("land", "+1", "District", "You get the district if you win the war.")
	return (
		ActionRow
		. listed(
			Fact.new("swords", "", name_of_it, about),
			act.bind(WarActions.declare_war.bind(state, player, aim, target), false),
			[prize],
			Look.money(Rules.WAR_COST),
			not WarActions.can_declare_war(state, player)
		)
		. refuse(Refusals.war(state, player))
	)


## Why the player can't start a war right now, or an empty string.
static func war_block(state: GameState) -> String:
	if state.is_at_war():
		return "You are already at war."
	if state.player().team_level == 0:
		return "You need a merc team first."
	if state.turn < state.peace_until:
		return "No war can start before Q%d." % state.peace_until
	var scheme := DistrictSheet.scheme_block(state)
	if scheme:
		return scheme
	if state.player().cash < Rules.WAR_COST:
		return "You can't afford it yet."
	return ""


static func _levels(state: GameState) -> PairedBars:
	return PairedBars.new(
		Fact.new("rank", "", "Team level", "The better team gains ground in a war."),
		state.player().team_level,
		state.rival().team_level,
		str,
		maxi(
			Economy.top_team_level(state, state.player()),
			Economy.top_team_level(state, state.rival())
		)
	)


## The war score, growing from the middle toward whoever is ahead.
static func _score(sheet: Sheet, state: GameState) -> void:
	var war := state.war
	var score := War.player_score(state)
	var row := Look.row(8)
	var goal := "You win at +%d and lose at −%d." % [Rules.WAR_GOAL, Rules.WAR_GOAL]
	row.add_child(Fact.new("swords", "", "War score", goal))
	var end := 0.5 + 0.5 * score / Rules.WAR_GOAL
	var color := Look.me if score >= 0 else Look.them
	row.add_child(CellBar.new(40, 24).show_parts([[minf(0.5, end), maxf(0.5, end), color]]))
	var figure := Look.label(Look.change(score), Look.BODY, color, Look.TEXT_BOLD)
	figure.custom_minimum_size.x = 104
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(figure)
	sheet.add(row)
	var attacker := "You" if war.attacker == GameState.PLAYER else state.rival().title()
	var aim := "up to %s" % Look.money(Rules.REPARATIONS)
	if war.aim == "district":
		aim = state.districts[war.target].title()
	elif war.aim == "votes":
		aim = "%d%% of the vote" % Rules.WAR_VOTES
	var quarter := "%d/%d" % [war.turns, Rules.WAR_TURNS]
	var draw := "A score within %d of zero is a draw at the end." % Rules.WAR_DRAW
	var anger := "Added every quarter in every district either corp owns."
	(
		sheet
		. facts(
			[
				Fact.new("target", aim, "War aim", "%s started the war for this." % attacker),
				Fact.new("calendar", quarter, "Quarters fought", draw),
				Fact.new("anger", Look.change(Rules.WAR_ANGER), "Anger", anger),
			]
		)
	)


## Stands in for hiring and training while one of them is going on.
static func _work(player: Corp) -> ActionRow:
	var left := Works.left_words(player.training_left)
	var about := "The team reaches level %d in %s." % [player.team_level + 1, left]
	return ActionRow.listed(Fact.new("train", "", "Training", about), Callable(), [], left, true)


static func _hire(player: Corp, act: Callable) -> ActionRow:
	var about := "One team. It guards your districts, and you need it to start a war."
	var can := WarActions.can_hire_team(player)
	if not can:
		about += " You can't afford it yet."
	var note := "What the team costs each quarter."
	return (
		ActionRow
		. listed(
			Fact.new("mercs", "", "Hire a team", about),
			act.bind(WarActions.hire_team.bind(player), false),
			[
				Fact.new("coin", Look.money(Rules.TEAM_UPKEEP), "Upkeep", note),
				_time(Rules.HIRE_TIME),
				Fact.new("materials", str(Rules.TEAM_MATERIALS), "Materials", "Their gear.")
			],
			Look.money(Rules.TEAM_COST),
			not can
		)
		. refuse(Refusals.hire_team(player))
	)


static func _train(state: GameState, act: Callable) -> ActionRow:
	var player := state.player()
	var can := WarActions.can_train_team(state, player)
	var about := "Raises the team to level %d, which costs more to keep." % (player.team_level + 1)
	if player.materials < Rules.TRAIN_MATERIALS:
		about += " You don't have enough materials."
	elif not can:
		about += " You can't afford it yet."
	var stock := "What the training uses up."
	return (
		ActionRow
		. listed(
			Fact.new("train", "", "Train", about),
			act.bind(WarActions.train_team.bind(state, player), false),
			[
				_time(Rules.TRAIN_TIME),
				Fact.new("materials", str(Rules.TRAIN_MATERIALS), "Materials", stock)
			],
			Look.money(Economy.train_cost(state, player)),
			not can
		)
		. refuse(Refusals.train_team(state, player))
	)


static func _time(quarters: int) -> Fact:
	return Fact.new("time", str(quarters), "Quarters", "How long it takes.")


static func _plan(player: Corp, plan: String, act: Callable) -> ActionRow:
	var beaten: String = Rules.PLANS[(Rules.PLANS.find(plan) + 1) % Rules.PLANS.size()]
	var chosen := player.plan == plan
	var row := ActionRow.new(
		Rules.PLAN_NAMES[plan],
		act.bind(WarActions.set_plan.bind(player, plan), false),
		false,
		chosen
	)
	row.custom_minimum_size.y = Look.TOUCH
	var ink := Look.ON_ACCENT if chosen else Look.text
	var effect: Array = {
		"press":
		["anger", Look.change(Rules.PRESS_ANGER), "Anger", "Added in your districts during a war."],
		"raid":
		[
			"cash",
			Look.money_change(War.raid_cash(player)),
			"Cash",
			"The most it takes from the rival each quarter of a war."
		],
		"guard":
		[
			"security",
			Look.change(Rules.GUARD_SECURITY),
			"Security",
			"Added in all your districts, in peace too."
		],
	}[plan]
	var wins := "Beats %s, which counts as one more level." % Rules.PLAN_NAMES[beaten].to_lower()
	row.content.add_child(Fact.new(PLAN_ICONS[plan], "", row.title, wins, ink))
	row.content.add_child(Look.paragraph(row.title, Look.BODY, ink, Look.DISPLAY))
	row.content.add_child(Fact.from_list(effect, ink))
	var versus := Fact.new(
		PLAN_ICONS[beaten], ">", "Beats %s" % Rules.PLAN_NAMES[beaten], wins, ink
	)
	versus.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.content.add_child(versus)
	return row
