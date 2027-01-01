class_name Costs
extends RefCounted
## What work needs besides cash, and how long it takes. Nothing here changes the game.


## The resource that an upgrade needs besides cash, and how much of it.
static func upgrade_resource(district: District) -> String:
	return Rules.UPGRADE_RESOURCE[district.industry]


static func upgrade_units(corp: Corp, district: District) -> int:
	if upgrade_resource(district) == "materials":
		return Economy.upgrade_materials(corp, district)
	return Rules.UPGRADE_UNITS[district.level]


static func upgrade_time(state: GameState, corp: Corp, district: District) -> int:
	var saved := int(district.skill("speed")) + Economy.upgrade_time_saved(state, corp)
	return maxi(Rules.UPGRADE_TIME[district.level] - saved, 1)


static func research_time(tech: String) -> int:
	var steps := Trees.steps(Trees.PROJECTS[tech].tree)
	for i in steps.size():
		if tech in steps[i]:
			return Rules.RESEARCH_TIME[mini(i, Rules.RESEARCH_TIME.size() - 1)]
	return Rules.RESEARCH_TIME[0]


## The cash for the science that is still missing when a project starts.
static func research_cost(corp: Corp, tech: String) -> int:
	return maxi(Rules.TECHS[tech].science - corp.science, 0) * Rules.SCIENCE_PRICE


static func campaign_influence(district: District) -> int:
	return district.level * Rules.CAMPAIGN_INFLUENCE
