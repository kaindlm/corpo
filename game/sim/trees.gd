class_name Trees
extends RefCounted
## The upgrade tree of each industry and the research trees, with every number they use.

## A district picks its branch with the upgrade to this level.
const FORK_LEVEL := 2

## Each branch has one building for each level from FORK_LEVEL up. The last one needs the research
## project in "needs".
const BRANCHES := {
	"power":
	{
		"grid":
		{
			"icon": "grid",
			"needs": "scabs",
			"buildings":
			[
				{"name": "Spare turbines", "effect": "Makes 2 more power."},
				{"name": "Resilient grid", "effect": "Makes 4 more power."},
				{
					"name": "Surplus desk",
					"effect": "Sells each unused power for $2M a quarter, up to $20M."
				},
			],
		},
		"meters":
		{
			"icon": "meters",
			"needs": "overtime",
			"buildings":
			[
				{"name": "Smart meters", "effect": "Earns 15% more."},
				{"name": "Meter on the meter", "effect": "Earns 30% more."},
				{
					"name": "Everyone's bill",
					"effect":
					"Also earns 15% of what each district next door makes, whoever owns it."
				},
			],
		},
		"blackout":
		{
			"icon": "blackout",
			"needs": "control",
			"buildings":
			[
				{"name": "Planned outages", "effect": "Rival districts next door earn 10% less."},
				{"name": "Unplanned outages", "effect": "Rival districts next door earn 20% less."},
				{
					"name": "Master switch",
					"effect": "Rival districts anywhere else in the city earn 10% less too."
				},
			],
		},
	},
	"factory":
	{
		"robots":
		{
			"icon": "robots",
			"needs": "scabs",
			"buildings":
			[
				{"name": "Robot shifts", "effect": "Makes 1 more material and half the smog."},
				{"name": "Dark floors", "effect": "Makes 2 more materials and no smog."},
				{
					"name": "Steady output",
					"effect": "Never goes on strike. From 75 anger it still earns 75%."
				},
			],
		},
		"contracts":
		{
			"icon": "contracts",
			"needs": "overtime",
			"buildings":
			[
				{"name": "Company store", "effect": "Earns 10% more."},
				{"name": "Company town", "effect": "Earns 20% more."},
				{
					"name": "Lifetime contracts",
					"effect": "Its most advanced service adds 6 less anger a quarter."
				},
			],
		},
		"kits":
		{
			"icon": "kits",
			"needs": "control",
			"buildings":
			[
				{
					"name": "Prefab yard",
					"effect": "Upgrades here and in your districts next door cost 10% less."
				},
				{
					"name": "Wall printers",
					"effect": "Upgrades here and in your districts next door cost 20% less."
				},
				{
					"name": "City in a box",
					"effect":
					"Upgrades in all your districts cost 20% less and take one quarter less."
				},
			],
		},
	},
	"clinic":
	{
		"labs":
		{
			"icon": "labs",
			"needs": "genes",
			"buildings":
			[
				{"name": "Trial ward", "effect": "Makes 1 more science."},
				{"name": "Paid volunteers", "effect": "Makes 2 more science."},
				{
					"name": "Patent office",
					"effect": "Pays $30M for each research project you finish."
				},
			],
		},
		"private":
		{
			"icon": "private",
			"needs": "billing",
			"buildings":
			[
				{"name": "Members' lounge", "effect": "Earns 15% more."},
				{"name": "Concierge care", "effect": "Earns 30% more."},
				{
					"name": "Penthouse hospital",
					"effect": "Earns 40% more while its people have a high or high-middle income."
				},
			],
		},
		"air":
		{
			"icon": "air",
			"needs": "bundles",
			"buildings":
			[
				{
					"name": "Oxygen bar",
					"effect": "Smog adds half the anger here and in your districts next door."
				},
				{
					"name": "Filter plan",
					"effect": "Smog adds no anger here and in your districts next door."
				},
				{
					"name": "Breathing licence",
					"effect": "Earns 60% more for each factory next door instead of 30%."
				},
			],
		},
	},
	"housing":
	{
		"stacks":
		{
			"icon": "stacks",
			"needs": "genes",
			"buildings":
			[
				{"name": "Bunk towers", "effect": "Has 40,000 more homes."},
				{"name": "Capsule stacks", "effect": "Has 80,000 more homes."},
				{
					"name": "Company voters",
					"effect": "People here vote for you even while they protest."
				},
			],
		},
		"gated":
		{
			"icon": "gated",
			"needs": "billing",
			"buildings":
			[
				{"name": "Front desk", "effect": "Earns 15% more."},
				{"name": "Gated blocks", "effect": "Earns 30% more."},
				{
					"name": "Private city",
					"effect": "Income levels can't fall here or in your districts next door."
				},
			],
		},
		"staff":
		{
			"icon": "staff",
			"needs": "bundles",
			"buildings":
			[
				{
					"name": "Worker dorms",
					"effect": "Earns 12% more for each working district next door instead of 8%."
				},
				{
					"name": "Shared beds",
					"effect": "Earns 16% more for each working district next door."
				},
				{
					"name": "Live-in staff",
					"effect": "Your working districts next door earn 10% more."
				},
			],
		},
	},
	"media":
	{
		"news":
		{
			"icon": "news",
			"needs": "sedatives",
			"buildings":
			[
				{
					"name": "Morning show",
					"effect": "Calms your districts next door by 2 a quarter instead of 1."
				},
				{"name": "News desk", "effect": "Calms your districts next door by 3 a quarter."},
				{
					"name": "The only channel",
					"effect": "Calms all your other districts by 2 a quarter."
				},
			],
		},
		"campaigns":
		{
			"icon": "campaigns",
			"needs": "combat",
			"buildings":
			[
				{"name": "Opinion desk", "effect": "Makes 1 more influence."},
				{"name": "Focus groups", "effect": "Makes 2 more influence."},
				{
					"name": "Consumer warnings",
					"effect": "Adds 2 anger a quarter in every rival district."
				},
			],
		},
		"ads":
		{
			"icon": "ads",
			"needs": "walls",
			"buildings":
			[
				{"name": "Ad screens", "effect": "Earns 15% more."},
				{"name": "Unskippable ads", "effect": "Earns 30% more."},
				{
					"name": "Ads in the sky",
					"effect": "Earns $2M a quarter for every 100,000 people in your districts."
				},
			],
		},
	},
	"security":
	{
		"patrols":
		{
			"icon": "patrols",
			"needs": "sedatives",
			"buildings":
			[
				{
					"name": "Street patrols",
					"effect": "Adds 35 security in your districts next door instead of 25."
				},
				{"name": "Checkpoints", "effect": "Adds 45 security in your districts next door."},
				{
					"name": "Crowd comfort unit",
					"effect": "Protests cost you no income here or in your districts next door."
				},
			],
		},
		"barracks":
		{
			"icon": "barracks",
			"needs": "combat",
			"buildings":
			[
				{"name": "Barracks", "effect": "Training your mercs costs $8M less."},
				{"name": "Drill yard", "effect": "Training your mercs costs $16M less."},
				{"name": "War academy", "effect": "Your mercs can be trained one level higher."},
			],
		},
		"agents":
		{
			"icon": "agents",
			"needs": "walls",
			"buildings":
			[
				{"name": "Informants", "effect": "Your agents succeed 10% more often."},
				{"name": "Safe houses", "effect": "Your agents succeed 20% more often."},
				{"name": "Offsite campus", "effect": "You can run one more initiative a quarter."},
			],
		},
	},
}

## Trees that every corp shares, then one for each corp. Only that corp can research its own, and
## the others have to steal from it.
const RESEARCH := {
	"operations": {"name": "Operations", "icon": "factory"},
	"customers": {"name": "Customers", "icon": "people"},
	"control": {"name": "Control", "icon": "media"},
	"lagoon": {"name": "Lagoon", "icon": "influence", "corp": "lagoon"},
	"bridge": {"name": "Ninth Bridge", "icon": "robot", "corp": "bridge"},
}

## "needs" lists the projects that open this one. Any of them is enough.
const PROJECTS := {
	"concrete":
	{
		"tree": "operations",
		"name": "Optimistic concrete",
		"icon": "wall",
		"science": 10,
		"needs": [],
		"effect": "Upgrades cost 25% less. Our engineers found savings in the safety margin.",
	},
	"scabs":
	{
		"tree": "operations",
		"name": "Continuity androids",
		"icon": "robot",
		"science": 18,
		"needs": ["concrete"],
		"effect": "Districts on strike still earn half.",
	},
	"overtime":
	{
		"tree": "operations",
		"name": "Volunteer overtime",
		"icon": "overtime",
		"science": 18,
		"needs": ["concrete"],
		"effect": "Power and factory districts earn 10% more.",
	},
	"control":
	{
		"tree": "operations",
		"name": "Central control",
		"icon": "control",
		"science": 18,
		"needs": ["concrete"],
		"effect": "Power districts make 1 more power a level.",
	},
	"selfbuild":
	{
		"tree": "operations",
		"name": "Self-building districts",
		"icon": "selfbuild",
		"science": 30,
		"needs": ["scabs", "overtime", "control"],
		"effect": "Upgrades need no materials.",
	},
	"profiles":
	{
		"tree": "customers",
		"name": "Customer profiles",
		"icon": "profiles",
		"science": 10,
		"needs": [],
		"effect": "All your districts earn 5% more.",
	},
	"billing":
	{
		"tree": "customers",
		"name": "Predictive billing",
		"icon": "bill",
		"science": 18,
		"needs": ["profiles"],
		"effect": "All your districts earn 15% more. Customers are charged before they decide.",
	},
	"genes":
	{
		"tree": "customers",
		"name": "Pharmacy genes",
		"icon": "genes",
		"science": 18,
		"needs": ["profiles"],
		"effect": "Clinics make 1 more science a level.",
	},
	"bundles":
	{
		"tree": "customers",
		"name": "Household bundles",
		"icon": "bundles",
		"science": 18,
		"needs": ["profiles"],
		"effect": "Clinics and housing earn 10% more.",
	},
	"total":
	{
		"tree": "customers",
		"name": "Total subscription",
		"icon": "total",
		"science": 30,
		"needs": ["billing", "genes", "bundles"],
		"effect": "The most advanced service adds 4 less anger a quarter in all your districts.",
	},
	"apologies":
	{
		"tree": "control",
		"name": "Automated apologies",
		"icon": "flowers",
		"science": 10,
		"needs": [],
		"effect": "Apology pop-ups calm 10 more anger. Our sincerity is now fully automated.",
	},
	"sedatives":
	{
		"tree": "control",
		"name": "Ad-funded sedatives",
		"icon": "pill",
		"science": 18,
		"needs": ["apologies"],
		"effect": "Anger falls by 2 more each quarter in all your districts.",
	},
	"combat":
	{
		"tree": "control",
		"name": "Combat genes",
		"icon": "combat",
		"science": 18,
		"needs": ["apologies"],
		"effect": "Your mercs fight one level higher.",
	},
	"walls":
	{
		"tree": "control",
		"name": "Listening walls",
		"icon": "walls",
		"science": 18,
		"needs": ["apologies"],
		"effect": "Your agents succeed 10% more often.",
	},
	"happy":
	{
		"tree": "control",
		"name": "Happiness controller",
		"icon": "happy",
		"science": 40,
		"needs": ["sedatives", "combat", "walls"],
		"effect": "None of your districts ends a quarter with more than 49 anger.",
	},
	"outrage":
	{
		"tree": "lagoon",
		"name": "Awareness templates",
		"icon": "outrage",
		"science": 14,
		"needs": [],
		"effect": "Funding activists adds 10 more anger.",
	},
	"audience":
	{
		"tree": "lagoon",
		"name": "Captive audience",
		"icon": "audience",
		"science": 24,
		"needs": ["outrage"],
		"effect": "Media districts make twice the influence.",
	},
	"tenants":
	{
		"tree": "bridge",
		"name": "Android tenants",
		"icon": "tenants",
		"science": 14,
		"needs": [],
		"effect": "Empty homes pay like full ones.",
	},
	"infantry":
	{
		"tree": "bridge",
		"name": "Robot infantry",
		"icon": "infantry",
		"science": 24,
		"needs": ["tenants"],
		"effect": "Your mercs cost nothing to keep.",
	},
}

## Shares are added for each of the first two buildings of a branch.
const METERS_INCOME := 0.15
const CONTRACTS_INCOME := 0.1
const PRIVATE_INCOME := 0.15
const GATED_INCOME := 0.15
const ADS_INCOME := 0.15
const GRID_POWER := 2
const SURPLUS_PRICE := 2
const MOST_SURPLUS := 10
const BILL_SHARE := 0.15
const BLACKOUT := 0.1
const ROBOT_MATERIALS := 1
const ROBOT_SMOG := 1
const ROBOT_STRIKE_INCOME := 0.75
const LIFETIME_CALM := 6
const KIT_DISCOUNT := 0.1
const KIT_TIME := 1
const LAB_SCIENCE := 1
const PATENT_PAY := 30
const PENTHOUSE_INCOME := 0.4
## The lowest income level that pays for it, as an index into Rules.INCOME_LEVELS.
const PENTHOUSE_LEVEL := 4
const AIR_CALM := 1
const LICENCE_SICKNESS := 2
const STACK_HOMES := 40000
const STAFF_WORKERS := 0.04
const LIVE_IN_INCOME := 0.1
const NEWS_CALM := 1
const CHANNEL_CALM := 2
const CAMPAIGN_INFLUENCE := 1
const ATTACK_ANGER := 2
const SKY_PAY := 2.0
const SKY_PEOPLE := 100000.0
const PATROL_SECURITY := 10
const BARRACKS_DISCOUNT := 8
const AGENT_ODDS := 0.1

const PROFILES_INCOME := 0.05
const OVERTIME_INCOME := 0.1
const BUNDLES_INCOME := 0.1
const CONTROL_POWER := 1
const GENES_SCIENCE := 1
const TOTAL_CALM := 4
const COMBAT_LEVELS := 1
const WALLS_ODDS := 0.1
const HAPPY_ANGER := 49
const OUTRAGE_ANGER := 10
const AUDIENCE_INFLUENCE := 2


## The buildings of a district's branch, or an empty list before it has one.
static func buildings(district: District) -> Array:
	if district.branch.is_empty():
		return []
	return BRANCHES[district.industry][district.branch].buildings


## The project the next upgrade of a district waits for, or an empty string.
static func needed_project(district: District) -> String:
	if district.branch.is_empty() or district.level != Rules.MAX_LEVEL - 1:
		return ""
	return BRANCHES[district.industry][district.branch].needs


## Projects of one research tree by step. Each step only needs projects of the step before it.
static func steps(tree: String) -> Array[Array]:
	var found: Array[Array] = []
	var placed: Array[String] = []
	while true:
		var step: Array[String] = []
		for id: String in PROJECTS:
			var project: Dictionary = PROJECTS[id]
			if project.tree != tree or id in placed:
				continue
			var ready: Callable = func(need: String) -> bool: return need in placed
			if project.needs.is_empty() or project.needs.any(ready):
				step.append(id)
		if step.is_empty():
			break
		placed.append_array(step)
		found.append(step)
	return found


## The research trees a corp can work on.
static func research_for(corp: Corp) -> Array[String]:
	var found: Array[String] = []
	for tree: String in RESEARCH:
		if RESEARCH[tree].get("corp", corp.id) == corp.id:
			found.append(tree)
	return found


static func is_open(corp: Corp, project: String) -> bool:
	if PROJECTS[project].tree not in research_for(corp):
		return false
	var needs: Array = PROJECTS[project].needs
	return needs.is_empty() or needs.any(corp.has_tech)


## Every branch that a project opens the last building of, as [industry, branch].
static func opened_by(project: String) -> Array[Array]:
	var found: Array[Array] = []
	for industry: String in BRANCHES:
		for branch: String in BRANCHES[industry]:
			if BRANCHES[industry][branch].needs == project:
				found.append([industry, branch])
	return found
