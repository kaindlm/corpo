class_name Skills
extends RefCounted
## What district leaders and merc captains can learn. Each has three paths of three skills, and a
## skill needs the one before it on its path. "gives" adds up in Leader.sum.

const PATHS := {
	"leader":
	{
		"squeeze":
		[
			{
				"id": "upsell",
				"name": "Upsell",
				"effect": "This district earns 6% more.",
				"shows": ["coin", "+6%", "Income"],
				"gives": {"income": 0.06},
			},
			{
				"id": "no_refunds",
				"name": "No refunds",
				"effect": "This district earns 8% more.",
				"shows": ["coin", "+8%", "Income"],
				"gives": {"income": 0.08},
			},
			{
				"id": "fine_print",
				"name": "Simplified terms",
				"effect": "This district earns 12% more.",
				"shows": ["coin", "+12%", "Income"],
				"gives": {"income": 0.12},
			},
		],
		"charm":
		[
			{
				"id": "open_door",
				"name": "Open door",
				"effect": "Anger here falls by 1 more each quarter.",
				"shows": ["anger", "−1", "Anger"],
				"gives": {"calm": 1},
			},
			{
				"id": "sincerity",
				"name": "Sincerity training",
				"effect": "Apology pop-ups here take off 10 more anger.",
				"shows": ["flowers", "−10", "Apology"],
				"gives": {"apology": 10},
			},
			{
				"id": "beloved",
				"name": "Locally adored",
				"effect": "Anger here falls by 2 more each quarter.",
				"shows": ["anger", "−2", "Anger"],
				"gives": {"calm": 2},
			},
		],
		"foreman":
		[
			{
				"id": "corners",
				"name": "Lean building",
				"effect": "Upgrades here cost 20% less cash.",
				"shows": ["cash", "−20%", "Upgrade cost"],
				"gives": {"discount": 0.2},
			},
			{
				"id": "night_shift",
				"name": "Night shift",
				"effect": "Upgrades here finish one quarter sooner.",
				"shows": ["time", "−1", "Quarters"],
				"gives": {"speed": 1},
			},
			{
				"id": "off_grid",
				"name": "Off the grid",
				"effect": "This district uses 2 less power. A power district makes 2 more.",
				"shows": ["bolt", "+2", "Power"],
				"gives": {"power": 2},
			},
		],
	},
	"captain":
	{
		"assault":
		[
			{
				"id": "heavy_kit",
				"name": "Heavy kit",
				"effect": "Adds 3 to your war score each quarter of a war.",
				"shows": ["swords", "+3", "War score"],
				"gives": {"war_score": 3},
			},
			{
				"id": "veterans",
				"name": "Veterans",
				"effect": "Adds 4 to your war score each quarter of a war.",
				"shows": ["swords", "+4", "War score"],
				"gives": {"war_score": 4},
			},
			{
				"id": "shock_troops",
				"name": "Rapid outreach",
				"effect": "Adds 5 to your war score each quarter of a war.",
				"shows": ["swords", "+5", "War score"],
				"gives": {"war_score": 5},
			},
		],
		"plunder":
		[
			{
				"id": "side_jobs",
				"name": "Side jobs",
				"effect": "The team earns $4M of its upkeep back each quarter.",
				"shows": ["coin", "+$4M", "Upkeep"],
				"gives": {"upkeep": 4},
			},
			{
				"id": "deep_pockets",
				"name": "Evidence collection",
				"effect": "A raid takes $6M more each quarter of a war.",
				"shows": ["cash", "+$6M", "Raids"],
				"gives": {"raid": 6},
			},
			{
				"id": "war_profits",
				"name": "Recovery fees",
				"effect": "A war you win pays $30M more, whatever it was about.",
				"shows": ["cash", "+$30M", "Won wars"],
				"gives": {"spoils": 30},
			},
		],
		"shield":
		[
			{
				"id": "checkpoints",
				"name": "Checkpoints",
				"effect": "Adds 8 security in all your districts.",
				"shows": ["security", "+8", "Security"],
				"gives": {"security": 8},
			},
			{
				"id": "escorts",
				"name": "Polite escorts",
				"effect": "A war adds 1 less anger in your districts each quarter.",
				"shows": ["anger", "−1", "Anger"],
				"gives": {"war_calm": 1},
			},
			{
				"id": "exit_clause",
				"name": "Exit clause",
				"effect": "A war you lose costs you half as much cash.",
				"shows": ["coin", "−50%", "Reparations"],
				"gives": {"loss_cut": 0.5},
			},
		],
	},
}


static func find(kind: String, id: String) -> Dictionary:
	for path: String in PATHS[kind]:
		for skill: Dictionary in PATHS[kind][path]:
			if skill.id == id:
				return skill
	return {}
