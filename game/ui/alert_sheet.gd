class_name AlertSheet
extends RefCounted
## Fills a sheet with the first alert on the list. The main button moves on to the next one.


## "answer" takes the number of the chosen option. "open" shows what the alert is about.
static func fill(sheet: Sheet, state: GameState, answer: Callable, open: Callable) -> void:
	var alert := state.alerts[0]
	sheet.heading(alert.title, false)
	sheet.text(alert.text)
	var options: Array = alert.get("options", [])
	for i in options.size():
		var choice := Look.choice(
			options[i].label, "", Events.describe(state, alert, i), answer.bind(i)
		)
		choice.disabled = not Events.can_choose(state, alert, i)
		sheet.add(choice)
	if options.is_empty() and alert.has("goto"):
		var name := "research"
		if alert.goto is int:
			name = state.districts[alert.goto].title()
		sheet.add(Look.button("Open " + name, open))
