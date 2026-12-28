class_name WarActions
extends RefCounted
## The moves a corp can make with mercs. They work like the ones in Actions.


static func can_hire_team(corp: Corp) -> bool:
	return corp.team_level == 0 and corp.cash >= Rules.TEAM_COST


static func hire_team(corp: Corp) -> bool:
	if not can_hire_team(corp):
		return false
	corp.cash -= Rules.TEAM_COST
	corp.team_level = 1
	return true


static func can_train_team(corp: Corp) -> bool:
	return (
		corp.team_level > 0
		and corp.team_level < Rules.MAX_TEAM_LEVEL
		and corp.cash >= Rules.TRAIN_COST
		and corp.materials >= Rules.TRAIN_MATERIALS
	)


static func train_team(corp: Corp) -> bool:
	if not can_train_team(corp):
		return false
	corp.cash -= Rules.TRAIN_COST
	corp.materials -= Rules.TRAIN_MATERIALS
	corp.team_level += 1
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


## With a target the attacker wants that district, and otherwise it wants money.
static func declare_war(state: GameState, corp: Corp, target: District = null) -> bool:
	if not can_declare_war(state, corp):
		return false
	if target != null and target.owner != state.opponent(corp).index:
		return false
	corp.cash -= Rules.WAR_COST
	corp.schemed = true
	state.war = {
		"attacker": corp.index,
		"aim": "money" if target == null else "district",
		"target": -1 if target == null else target.index,
		"score": 0.0,
		"turns": 0,
	}
	return true


## Gives a district to the winner of a war.
static func occupy(district: District, corp: Corp) -> void:
	Actions.transfer(district, corp)
	district.anger = maxi(district.anger, Rules.OCCUPIED_ANGER)
