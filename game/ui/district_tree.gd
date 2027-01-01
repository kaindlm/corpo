class_name DistrictTree
extends RefCounted
## Fills a full screen with the upgrade tree of one of the player's districts. "act" takes a
## Callable that makes a move, and "open_research" the project to show.

## The id of the node for level 1. The others are a branch and a level, such as "grid 2".
const ROOT := "root"


static func fill(
	sheet: Sheet, state: GameState, district: District, act: Callable, open_research: Callable
) -> void:
	var level := "%d/%d" % [district.level, Rules.MAX_LEVEL]
	var about := "A district can reach level %d." % Rules.MAX_LEVEL
	var facts: Array[Fact] = [Fact.new(district.industry, level, "Level", about, Look.me)]
	var stock := "What you have."
	var player := state.player()
	facts.append(Fact.new("cash", Look.money(player.cash), "Cash", stock))
	var resource := Costs.upgrade_resource(district)
	facts.append(Fact.new(resource, str(player.get(resource)), resource.capitalize(), stock))
	if district.industry != "power":
		var spare := Economy.spare_power(state, player)
		var color := Look.text if spare > 0 else Look.WARNING
		var use := "An upgrade needs 1 power to spare."
		facts.append(Fact.new("bolt", str(maxi(spare, 0)), "Spare power", use, color))
	sheet.heading(district.title(), facts, Look.me)
	var view := TreeView.new()
	var note := TreeNote.new()
	var choose := func(id: String) -> void:
		view.select(id)
		_explain(note, state, district, id, act, open_research)
	view.chosen.connect(choose)
	var first := first_choice(district)
	view.show_nodes(nodes(state.player(), district), first, _levels(district))
	_explain(note, state, district, first, act, open_research)
	sheet.add(view)
	sheet.add(note)


## Before the branch is picked nothing is selected for the player, because the pick is for good.
static func first_choice(district: District) -> String:
	var branch := _picked(district)
	if branch.is_empty():
		return ROOT
	return "%s %d" % [branch, mini(district.level + 1, Rules.MAX_LEVEL)]


## Its branch, or the one that is being built.
static func _picked(district: District) -> String:
	return district.branch if district.branch else district.next_branch


static func nodes(player: Corp, district: District) -> Array[Dictionary]:
	var branches: Dictionary = Trees.BRANCHES[district.industry]
	var made: Array[Dictionary] = [
		{
			"id": ROOT,
			"name": Rules.INDUSTRIES[district.industry].name,
			"icon": district.industry,
			"state": TreeView.State.OWNED,
			"column": 0,
			"row": (branches.size() - 1) / 2.0,
			"mark": "check",
		}
	]
	if district.opening:
		made[0].state = TreeView.State.RUNNING
		made[0].merge(_work(district, Rules.BUILD_TIME), true)
	for branch: String in branches:
		var before := ROOT
		for step in branches[branch].buildings.size():
			var level: int = Trees.FORK_LEVEL + step
			var node := {
				"id": "%s %d" % [branch, level],
				"name": branches[branch].buildings[step].name,
				"icon": branches[branch].icon,
				"state": _state(player, district, branch, level),
				"column": level - 1,
				"row": branches.keys().find(branch),
				"from": [before],
			}
			if node.state == TreeView.State.OWNED:
				node.mark = "check"
			elif node.state == TreeView.State.RUNNING:
				node.merge(_work(district, Rules.UPGRADE_TIME[district.level]))
			elif level == Rules.MAX_LEVEL and not player.has_tech(branches[branch].needs):
				node.mark = Trees.PROJECTS[branches[branch].needs].icon
			made.append(node)
			before = node.id
	return made


## The quarters left, for the node that is being built.
static func _work(district: District, time: int) -> Dictionary:
	return {
		"figure": str(district.building),
		"mark": "time",
		"share": 1.0 - float(district.building) / time,
	}


static func _state(player: Corp, district: District, branch: String, level: int) -> TreeView.State:
	if _picked(district) not in ["", branch]:
		return TreeView.State.CLOSED
	if district.branch == branch and district.level >= level:
		return TreeView.State.OWNED
	if level > district.level + 1 or district.opening:
		return TreeView.State.LOCKED
	if district.building > 0:
		return TreeView.State.RUNNING
	var project := Trees.needed_project(district)
	if project and not player.has_tech(project):
		return TreeView.State.LOCKED
	return TreeView.State.OPEN


## What the columns are: each level, and the services it opens.
static func _levels(district: District) -> Array[Array]:
	var made: Array[Array] = []
	for level in range(1, Rules.MAX_LEVEL + 1):
		var services: Array[String] = []
		for tier in Rules.TIER_LEVEL.size():
			if Rules.TIER_LEVEL[tier] == level:
				services.append(district.tier_name(tier))
		made.append(["Level %d" % level, ", ".join(services)])
	return made


static func _explain(
	note: TreeNote,
	state: GameState,
	district: District,
	id: String,
	act: Callable,
	open_research: Callable
) -> void:
	if id == ROOT:
		var industry: Dictionary = Rules.INDUSTRIES[district.industry]
		note.show_node(industry.name, industry.effect)
		return
	var branch := id.get_slice(" ", 0)
	var level := int(id.get_slice(" ", 1))
	var rule: Dictionary = Trees.BRANCHES[district.industry][branch]
	var building: Dictionary = rule.buildings[level - Trees.FORK_LEVEL]
	var words: String = building.effect
	var moves: Array[Control] = []
	var status := _state(state.player(), district, branch, level)
	if status == TreeView.State.OPEN:
		if district.branch.is_empty():
			words += " The other branches close for good."
		moves.append(DistrictSheet.upgrade_row(state, district, branch, act))
	elif status == TreeView.State.RUNNING:
		words += " Ready in %s." % Works.left_words(district.building)
	elif status == TreeView.State.LOCKED and level == Rules.MAX_LEVEL:
		if not state.player().has_tech(rule.needs):
			moves.append(_research_row(rule.needs, open_research))
	note.show_node(building.name, words, moves)


## Leads to the research project that a building waits for.
static func _research_row(project: String, open_research: Callable) -> ActionRow:
	var rule: Dictionary = Trees.PROJECTS[project]
	var needs := "This building needs the project. %s" % rule.effect
	return ActionRow.listed(
		Fact.new(rule.icon, "", "Research %s" % rule.name, needs),
		open_research.bind(project),
		[],
		""
	)
