extends GutTest
## The tree control, apart from what the game puts in it.


func _view(states: Array) -> TreeView:
	var view := TreeView.new()
	add_child_autofree(view)
	view.size = Vector2(1000, 400)
	var nodes := []
	for i in states.size():
		var node := {"id": str(i), "name": "Node", "icon": "up", "state": states[i]}
		node.merge({"column": i, "row": 0.5, "from": [str(i - 1)] if i else []})
		nodes.append(node)
	view.show_nodes(nodes, "0")
	return view


func test_nodes_fill_the_width_in_columns() -> void:
	var view := _view([TreeView.State.OWNED, TreeView.State.OPEN, TreeView.State.LOCKED])
	for i in 3:
		assert_gte(view.button(str(i)).size.y, float(Look.TOUCH))
	assert_eq(view.button("0").position.x, 0.0)
	assert_almost_eq(view.button("2").position.x + view.button("2").size.x, 1000.0, 1.0)
	var gap := view.button("1").position.x - view.button("0").size.x
	assert_almost_eq(gap, TreeView.LINK, 0.1)


func test_a_tap_says_which_node_and_changes_nothing_itself() -> void:
	var view := _view([TreeView.State.OWNED, TreeView.State.CLOSED])
	watch_signals(view)
	view.button("1").pressed.emit()
	await wait_process_frames(1)
	assert_signal_emitted_with_parameters(view, "chosen", ["1"])
	assert_eq(view.selected, "0")
	view.select("1")
	assert_eq(view.selected, "1")


func test_only_links_to_what_can_be_reached_are_lit() -> void:
	var states := TreeView.State
	var view := _view([states.OWNED, states.OWNED, states.OPEN, states.LOCKED])
	assert_true(view._is_lit("0", "1"))
	assert_true(view._is_lit("1", "2"))
	assert_false(view._is_lit("2", "3"))


func test_every_icon_of_the_trees_is_drawn() -> void:
	var names: Array[String] = ["lock"]
	for industry: String in Trees.BRANCHES:
		for branch: String in Trees.BRANCHES[industry]:
			names.append(Trees.BRANCHES[industry][branch].icon)
	for project: String in Trees.PROJECTS:
		names.append(Trees.PROJECTS[project].icon)
	for icon in names:
		assert_true(ResourceLoader.exists(Look.ICONS % icon), icon)


func test_names_fit_on_a_narrow_phone() -> void:
	# Four columns of a 16:9 phone, less the icons and the room around them.
	var room := (1240.0 - TreeView.LINK * 3) / 4 - 28 - TreeView.NODE_ICON - TreeView.MARK - 20
	for industry: String in Trees.BRANCHES:
		for branch: Dictionary in Trees.BRANCHES[industry].values():
			for building: Dictionary in branch.buildings:
				var wide := Look.DISPLAY.get_multiline_string_size(
					building.name, 0, room, Look.SMALL
				)
				assert_lte(wide.x, room, building.name)
				assert_lte(wide.y, TreeView.NODE_HEIGHT - 20, building.name)
