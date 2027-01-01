class_name Rival
extends RefCounted
## Plays one turn for a computer corp, using the same Actions as the player.

const RESERVE := 12
const SAFE_ANGER := 48
## How often it schemes. Raising this is the simplest way to make a harder rival.
const SCHEME_CHANCE := 0.5
## Skip a purchase that would take longer than this many turns to pay for itself.
const LONGEST_PAYBACK := 9.0
## What it thinks a unit of science, materials or influence is worth, in millions of dollars.
const UNIT_VALUE := 2.0
## It won't send agents into a district with worse odds than this.
const WORST_ODDS := 0.3
## How often it starts a war when it can and its team is at least as good as the other one.
const WAR_CHANCE := 0.35
const NEW_PLAN_CHANCE := 0.4
## Cash it keeps after paying for mercs, so growing comes first.
const TEAM_RESERVE := 40
const MATERIAL_RESERVE := 5
const FIRST_TEAM_TURN := 4
## Even without a war it wants one more team level each time this many turns pass.
const TURNS_PER_TEAM_LEVEL := 7


## Returns what the other corps would notice, as sentences.
static func play(
	state: GameState, corp: Corp, scheme_chance := SCHEME_CHANCE, war_chance := WAR_CHANCE
) -> Array[String]:
	var moves: Array[String] = []
	_calm(corp, state)
	_consider_war(state, corp, war_chance)
	if state.rng.randf() < scheme_chance:
		for i in Economy.scheme_limit(state, corp):
			_scheme(state, corp, moves)
	_invest(state, corp, moves)
	_run_team(state, corp, moves)
	_research(state, corp, moves)
	if state.turn in Rules.ELECTION_TURNS:
		Elections.pledge(state, corp, state.rng.randi_range(50, 100))
	set_tiers(state, corp)
	return moves


## Squeezes each district as hard as it can take without protests.
static func set_tiers(state: GameState, corp: Corp) -> void:
	for district in state.owned_by(corp):
		var best := 0
		for tier in district.harshest_tier() + 1:
			if district.anger + Economy.anger_change(state, district, tier) <= SAFE_ANGER:
				best = tier
		Actions.set_tier(corp, district, best)


static func _calm(corp: Corp, state: GameState) -> void:
	for district in state.owned_by(corp):
		if district.anger >= Rules.PROTEST:
			Actions.campaign(corp, district)


static func _invest(state: GameState, corp: Corp, moves: Array[String]) -> void:
	for i in Rules.DISTRICTS:
		var best := _best_investment(state, corp)
		if best.is_empty() or corp.cash - best.cost < RESERVE:
			return
		var district: District = best.district
		if best.industry == "upgrade":
			Actions.upgrade(state, corp, district, _favorite(state, district))
			moves.append("It upgraded %s to level %d." % [district.title(), district.level])
		else:
			Actions.buy(state, corp, district, best.industry)
			var kind: String = Rules.INDUSTRIES[district.industry].name.to_lower()
			moves.append("It bought %s (%s)." % [district.title(), kind])


static func _best_investment(state: GameState, corp: Corp) -> Dictionary:
	var best := {}
	var shortest := LONGEST_PAYBACK
	for option in _investments(state, corp):
		var payback := float(option.cost) / maxf(_gain(state, corp, option), 0.1)
		if payback < shortest:
			shortest = payback
			best = option
	return best


static func _investments(state: GameState, corp: Corp) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for district in state.districts:
		if district.owner == corp.index and district.level < Rules.MAX_LEVEL:
			var project := Trees.needed_project(district)
			if project and not corp.has_tech(project):
				continue
			if corp.materials < Economy.upgrade_materials(corp, district):
				continue
			var cost := Economy.upgrade_cost(state, corp, district)
			options.append({"district": district, "industry": "upgrade", "cost": cost})
		elif district.owner == District.NOBODY and not district.refuses(corp.index, state.turn):
			if district.is_vacant() and corp.materials < Rules.BUILD_MATERIALS:
				continue
			var cost := Economy.price(state, corp, district)
			var kinds: Array = Rules.INDUSTRIES.keys() if district.is_vacant() else [""]
			for kind: String in kinds:
				options.append({"district": district, "industry": kind, "cost": cost})
	return options


## What the corp gains each quarter, found by trying the change and undoing it.
static func _gain(state: GameState, corp: Corp, option: Dictionary) -> float:
	var district: District = option.district
	var before := district.to_data()
	var worth := _quarterly_worth(state, corp)
	if option.industry == "upgrade":
		district.next_branch = _favorite(state, district)
		district.upgrade()
	else:
		district.owner = corp.index
		district.tier = 1
		if district.is_vacant():
			district.industry = option.industry
	var gain := _quarterly_worth(state, corp) - worth
	for field: String in before:
		district.set(field, before[field])
	return gain


static func _quarterly_worth(state: GameState, corp: Corp) -> float:
	var made := Economy.production(state, corp)
	var units: int = made.science + made.materials + made.influence
	return Economy.corp_income(state, corp) + UNIT_VALUE * units


## The branch it picks for a district. It differs between games but not within one.
static func _favorite(state: GameState, district: District) -> String:
	var branches: Array = Trees.BRANCHES[district.industry].keys()
	return branches[posmod(state.rng.seed + district.index, branches.size())]


## Works toward the last building of a district it has upgraded, and otherwise on anything open.
static func _research(state: GameState, corp: Corp, moves: Array[String]) -> void:
	var order: Array[String] = []
	for district in state.owned_by(corp):
		if district.branch and district.level < Rules.MAX_LEVEL:
			var goal: String = Trees.BRANCHES[district.industry][district.branch].needs
			if not corp.has_tech(goal):
				order.append(goal)
				order.append_array(Trees.PROJECTS[goal].needs)
	var rest: Array = Trees.PROJECTS.keys()
	while not rest.is_empty():
		order.append(rest.pop_at(state.rng.randi_range(0, rest.size() - 1)))
	for tech in order:
		if Actions.research(corp, tech):
			moves.append("It is researching %s." % Rules.TECHS[tech].name.to_lower())
			return


static func _run_team(state: GameState, corp: Corp, moves: Array[String]) -> void:
	var foe := state.opponent(corp)
	if corp.team_level == 0:
		if state.turn >= FIRST_TEAM_TURN and corp.cash >= Rules.TEAM_COST + TEAM_RESERVE:
			WarActions.hire_team(corp)
			moves.append("It hired a merc team.")
	else:
		var wanted := maxi(
			foe.team_level + int(state.is_at_war()), 1 + state.turn / TURNS_PER_TEAM_LEVEL
		)
		var spare := corp.materials - Rules.TRAIN_MATERIALS
		var can_spare := spare >= MATERIAL_RESERVE or state.is_at_war()
		if (
			corp.team_level < wanted
			and can_spare
			and corp.cash >= Economy.train_cost(state, corp) + TEAM_RESERVE
		):
			if WarActions.train_team(state, corp):
				moves.append("It trained its mercs to level %d." % corp.team_level)
	if state.rng.randf() < NEW_PLAN_CHANCE:
		WarActions.set_plan(corp, Rules.PLANS[state.rng.randi_range(0, Rules.PLANS.size() - 1)])


static func _consider_war(state: GameState, corp: Corp, chance: float) -> void:
	var foe := state.opponent(corp)
	if corp.team_level < foe.team_level or not WarActions.can_declare_war(state, corp):
		return
	if state.rng.randf() >= chance:
		return
	var lands := state.owned_by(foe)
	if lands.size() > 2 and state.rng.randf() < 0.5:
		var target := lands[state.rng.randi_range(0, lands.size() - 1)]
		WarActions.declare_war(state, corp, "district", target)
		return
	var wants_votes := Elections.next_turn(state.turn) > 0 and state.rng.randf() < 0.5
	WarActions.declare_war(state, corp, "votes" if wants_votes else "money")


static func _scheme(state: GameState, corp: Corp, moves: Array[String]) -> void:
	var targets := state.owned_by(state.opponent(corp))
	targets.sort_custom(func(a: District, b: District) -> bool: return a.anger > b.anger)
	for district in targets:
		if Actions.force_sale(state, corp, district):
			moves.append("It forced you to sell %s." % district.title())
			return
	for district in targets:
		if not Actions.can_stir(state, corp, district) or district.anger < SAFE_ANGER / 2.0:
			continue
		if Economy.stir_odds(state, corp, district) < WORST_ODDS:
			continue
		if Actions.stir(state, corp, district) == "worked":
			var line := "Its agents stirred up %s, adding %d anger."
			moves.append(line % [district.title(), Economy.stir_anger(corp)])
		else:
			moves.append("Its agents were caught in %s." % district.title())
		return
	var tech := Actions.steal(state, corp)
	if tech == "caught":
		moves.append("Its spies were caught in your labs.")
	elif tech:
		moves.append("It stole %s from you." % Rules.TECHS[tech].name.to_lower())
