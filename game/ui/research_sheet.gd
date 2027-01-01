class_name ResearchSheet
extends RefCounted
## Fills a full screen with the research trees, one at a time.

## Room for the biggest tree.
const COLUMNS := 3
const ROWS := 3


## "project" is the one to show first. Without it, that is the running one or the first open one.
static func fill(sheet: Sheet, state: GameState, act: Callable, project := "") -> void:
	var player := state.player()
	var facts: Array[Fact] = []
	if player.researching:
		var rule: Dictionary = Trees.PROJECTS[player.researching]
		facts.append(Fact.new(rule.icon, _progress(player), rule.name, rule.effect, Look.me))
	var made: int = Economy.production(state, player).science
	var stock := "You make %d a quarter. A project is done once you have enough." % made
	facts.append(Fact.new("science", str(player.science), "Science", stock))
	sheet.heading("Research", facts)
	var tabs := Look.row(Sheet.ROW_GAP)
	var view := TreeView.new()
	view.least = Vector2i(COLUMNS, ROWS)
	var note := TreeNote.new()
	var choose := func(id: String) -> void:
		view.select(id)
		_explain(note, state, id, act)
	view.chosen.connect(choose)
	sheet.add(tabs)
	sheet.add(view)
	sheet.add(note)
	_show_project(tabs, view, note, state, act, project if project else first_choice(player))


## The running project, or the first one that could start, or any at all.
static func first_choice(player: Corp) -> String:
	if player.researching:
		return player.researching
	for project: String in Trees.PROJECTS:
		if Actions.can_research(player, project):
			return project
	return Trees.PROJECTS.keys()[0]


static func nodes(player: Corp, tree: String) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var steps := Trees.steps(tree)
	for column in steps.size():
		for place in steps[column].size():
			var id: String = steps[column][place]
			var rule: Dictionary = Trees.PROJECTS[id]
			var node := {
				"id": id,
				"name": rule.name,
				"icon": rule.icon,
				"state": _state(player, id),
				"column": column,
				"row": place + (ROWS - steps[column].size()) / 2.0,
				"from": rule.needs,
			}
			if node.state == TreeView.State.OWNED:
				node.mark = "check"
			else:
				node.figure = str(rule.science)
				node.mark = "science"
			if node.state == TreeView.State.RUNNING:
				node.figure = _progress(player)
				node.share = float(player.science) / rule.science
			made.append(node)
	return made


static func _state(player: Corp, project: String) -> TreeView.State:
	if player.has_tech(project):
		return TreeView.State.OWNED
	if player.researching == project:
		return TreeView.State.RUNNING
	return TreeView.State.OPEN if Trees.is_open(player, project) else TreeView.State.LOCKED


static func _progress(player: Corp) -> String:
	var need: int = Trees.PROJECTS[player.researching].science
	return "%d/%d" % [mini(player.science, need), need]


static func _show_project(
	tabs: HBoxContainer,
	view: TreeView,
	note: TreeNote,
	state: GameState,
	act: Callable,
	project: String
) -> void:
	var player := state.player()
	var tree: String = Trees.PROJECTS[project].tree
	for child in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	for other in Trees.research_for(player):
		var ids := Trees.PROJECTS.keys().filter(
			func(id: String) -> bool: return Trees.PROJECTS[id].tree == other
		)
		var owned := ids.filter(player.has_tech).size()
		var words := "%s %d/%d" % [Trees.RESEARCH[other].name, owned, ids.size()]
		var open := _show_project.bind(tabs, view, note, state, act, _first_in(player, ids))
		var tab := Look.button(words, open, false, Trees.RESEARCH[other].icon, other == tree)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
	view.show_nodes(nodes(player, tree), project)
	_explain(note, state, project, act)


static func _first_in(player: Corp, ids: Array) -> String:
	for state: TreeView.State in [TreeView.State.RUNNING, TreeView.State.OPEN]:
		for id: String in ids:
			if _state(player, id) == state:
				return id
	return ids[0]


static func _explain(note: TreeNote, state: GameState, project: String, act: Callable) -> void:
	var player := state.player()
	var rule: Dictionary = Trees.PROJECTS[project]
	var words: String = rule.effect
	var status := _state(player, project)
	var moves: Array[Control] = []
	if status == TreeView.State.OPEN:
		moves.append(_start_row(player, project, act))
	elif status == TreeView.State.LOCKED:
		words += " Needs %s first." % _names(rule.needs)
	var opens: Array[Fact] = []
	for pair in Trees.opened_by(project):
		var branch: Dictionary = Trees.BRANCHES[pair[0]][pair[1]]
		var building: Dictionary = branch.buildings[-1]
		var where: String = Rules.INDUSTRIES[pair[0]].name
		var what := "%s, level %d. %s" % [where, Rules.MAX_LEVEL, building.effect]
		opens.append(Fact.new(branch.icon, "", building.name, what))
	note.show_node(rule.name, words, moves, opens)


static func _names(projects: Array) -> String:
	var names := projects.map(func(id: String) -> String: return Trees.PROJECTS[id].name)
	if names.size() < 2:
		return names[0]
	return ", ".join(names.slice(0, -1)) + " or " + names[-1]


static func _start_row(player: Corp, project: String, act: Callable) -> ActionRow:
	var rule: Dictionary = Trees.PROJECTS[project]
	var can := Actions.can_research(player, project)
	var about := "The lab works on one project at a time."
	return (
		ActionRow
		. listed(
			Fact.new("science", "", "Start research", about),
			act.bind(Actions.research.bind(player, project), false),
			[],
			str(rule.science),
			not can
		)
		. refuse(Refusals.research(player, project))
	)
