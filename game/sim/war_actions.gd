class_name WarActions
extends RefCounted
## The moves a corp can make with mercs. They work like the ones in Actions.


static func can_hire_team(corp: Corp) -> bool:
	return (
		corp.team_level == 0
		and corp.training_left == 0
		and corp.cash >= Rules.TEAM_COST
		and corp.materials >= Rules.TEAM_MATERIALS
	)


static func hire_team(corp: Corp) -> bool:
	if not can_hire_team(corp):
		return false
	corp.cash -= Rules.TEAM_COST
	corp.materials -= Rules.TEAM_MATERIALS
	corp.training_left = Rules.HIRE_TIME
	return true


static func can_train_team(state: GameState, corp: Corp) -> bool:
	return (
		corp.team_level > 0
		and corp.training_left == 0
		and corp.team_level < Economy.top_team_level(state, corp)
		and corp.cash >= Economy.train_cost(state, corp)
		and corp.materials >= Rules.TRAIN_MATERIALS
	)


static func train_team(state: GameState, corp: Corp) -> bool:
	if not can_train_team(state, corp):
		return false
	corp.cash -= Economy.train_cost(state, corp)
	corp.materials -= Rules.TRAIN_MATERIALS
	corp.training_left = Rules.TRAIN_TIME
	return true


static func set_plan(corp: Corp, plan: String) -> bool:
	if corp.team_level == 0 or not Rules.PLAN_NAMES.has(plan):
		return false
	corp.plan = plan
	return true


static func can_declare_war(state: GameState, corp: Corp) -> bool:
	return (
		corp.team_level > 0
		and not state.is_at_war()
		and state.turn >= state.peace_until
		and Actions.can_scheme(state, corp, Rules.WAR_COST)
	)


## The aim is one of Rules.WAR_AIMS, and only a district needs a target.
static func declare_war(state: GameState, corp: Corp, aim: String, target: District = null) -> bool:
	if not can_declare_war(state, corp) or aim not in Rules.WAR_AIMS:
		return false
	if (aim == "district") != (target != null):
		return false
	if target != null and target.owner != state.opponent(corp).index:
		return false
	if aim == "votes" and Elections.next_turn(state.turn) == 0:
		return false
	corp.cash -= Rules.WAR_COST
	corp.schemes += 1
	state.war = {
		"attacker": corp.index,
		"aim": aim,
		"target": -1 if target == null else target.index,
		"score": 0.0,
		"turns": 0,
	}
	return true


## Gives a district to the winner of a war.
static func occupy(district: District, corp: Corp) -> void:
	Actions.transfer(district, corp)
	district.anger = maxi(district.anger, Rules.OCCUPIED_ANGER)
