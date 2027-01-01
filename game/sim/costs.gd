class_name Costs
extends RefCounted
## What work needs besides cash, and how long it takes. Nothing here changes the game.


## The resource that an upgrade needs besides cash, and how much of it.
static func upgrade_resource(district: District) -> String:
	return Rules.UPGRADE_RESOURCE[district.industry]


static func upgrade_units(_corp: Corp, district: District) -> int:
	if upgrade_resource(district) == "materials":
		return Rules.UPGRADE_MATERIALS[district.level]
	return Rules.UPGRADE_UNITS[district.level]


static func upgrade_time(district: District) -> int:
	return maxi(Rules.UPGRADE_TIME[district.level] - int(district.skill("speed")), 1)


static func research_time(_tech: String) -> int:
	return Rules.RESEARCH_TIME[0]


## The cash for the science that is still missing when a project starts.
static func research_cost(corp: Corp, tech: String) -> int:
	return maxi(Rules.TECHS[tech].science - corp.science, 0) * Rules.SCIENCE_PRICE


static func campaign_influence(district: District) -> int:
	return district.level * Rules.CAMPAIGN_INFLUENCE
