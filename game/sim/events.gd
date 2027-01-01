class_name Events
extends RefCounted
## Random events that ask the player for a decision.
##
## "where" picks the district an event is about: "any", an industry, "angry" or "squeezed".
## An option can change "cash", "anger" in that district, "anger_all" in all the player's
## districts, "rival_anger" in all the rival's, and "level" of that district. "sell" hands the
## district to the rival for its offer.

const DECK: Array[Dictionary] = [
	{
		"id": "surgery_ad",
		"where": "clinic",
		"title": "A patient woke up during the ads",
		"text": "Surgery in %s ran long because the sponsor had not finished speaking.",
		"options":
		[
			{"label": "Refund the ad", "cash": -12, "anger": -12},
			{"label": "Bill for the extra viewing time", "cash": 15, "anger": 10},
		],
	},
	{
		"id": "sponsor_mayor",
		"where": "any",
		"title": "The mayor's campaign has an opening",
		"text": "It is between slogans. A donation would get %s a park, or you a tax credit.",
		"options":
		[
			{"label": "Donate for the park", "cash": -18, "anger": -20},
			{"label": "Take the tax credit", "cash": 20, "anger_all": 5},
			{"label": "Let the voters decide"},
		],
	},
	{
		"id": "unsubscribers",
		"where": "angry",
		"title": "The Unsubscribers claim a bombing",
		"text": "They blew up a billboard in %s. It was still charging people to look at it.",
		"options":
		[
			{"label": "Send security", "cash": -10, "anger": 8, "anger_all": -4},
			{"label": "Meet their demands", "cash": -25, "anger": -25},
			{"label": "Sell tickets to the crater", "cash": 15, "anger": 14},
		],
	},
	{
		"id": "lab_leak",
		"where": "clinic",
		"title": "Something left the lab",
		"text": "A research sample in %s let itself out. It has your logo on it.",
		"options":
		[
			{"label": "Clean it up", "cash": -30},
			{"label": "Call it a wellness trial", "anger": 18},
			{"label": "Sell the antidote", "cash": 25, "anger_all": 9},
		],
	},
	{
		"id": "smart_doors",
		"where": "housing",
		"title": "The doors want an update",
		"text": "Front doors in %s will not open until residents accept the new terms.",
		"options":
		[
			{"label": "Cancel the update", "cash": -8, "anger": -6},
			{"label": "Charge to skip it", "cash": 14, "anger": 9},
		],
	},
	{
		"id": "founder_statue",
		"where": "any",
		"title": "The founder's statue is finished",
		"text": "It is in %s, it is 90 meters tall, and it blocks the sun.",
		"options":
		[
			{"label": "Take it down", "cash": -15, "anger": -10},
			{"label": "Sell window seats on the sunny side", "cash": 12, "anger": 8},
			{"label": "Leave it up", "anger": 4},
		],
	},
	{
		"id": "robot_union",
		"where": "factory",
		"title": "The robots have formed a union",
		"text": "Machines in %s copied the idea from a break room poster.",
		"options":
		[
			{"label": "Recognize the union", "cash": -14, "anger": -14},
			{"label": "Restore factory settings", "anger": 6},
			{"label": "Rent them to other unions", "cash": 16, "anger": 10},
		],
	},
	{
		"id": "blackout",
		"where": "power",
		"title": "The lights went out",
		"text": "%s had three quiet hours without ads. Residents say they slept.",
		"options":
		[
			{"label": "Repair the grid", "cash": -15, "anger": -5},
			{"label": "Bill it as premium darkness", "cash": 15, "anger": 11},
		],
	},
	{
		"id": "guard_hours",
		"where": "security",
		"title": "Guards answered a free call",
		"text": "Two officers in %s helped someone who had let their plan lapse.",
		"options":
		[
			{"label": "Promote them", "cash": -8, "anger": -14},
			{"label": "Invoice the victim", "cash": 10, "anger": 9},
		],
	},
	{
		"id": "sad_finale",
		"where": "media",
		"title": "The finale tested badly",
		"text": "Viewers in %s were asked to pay to change the ending. They want it back free.",
		"options":
		[
			{"label": "Release the happy ending", "cash": -10, "anger": -12},
			{"label": "Auction it to one viewer", "cash": 18, "anger": 10},
		],
	},
	{
		"id": "colony_ad",
		"where": "angry",
		"title": "The Mars colony needs workers",
		"text": "It will pay for volunteers from %s. The form does not mention a return trip.",
		"options":
		[
			{"label": "Recruit the angriest", "cash": 10, "anger": -15, "anger_all": 4},
			{"label": "Print the small print larger", "anger": -5},
		],
	},
	{
		"id": "leak",
		"where": "any",
		"title": "A rival memo landed on your desk",
		"text": "It calls customers in both your districts and theirs 'livestock with logins'.",
		"options":
		[
			{"label": "Publish it", "cash": -10, "rival_anger": 10},
			{"label": "Sell it back to them", "cash": 18},
		],
	},
	{
		"id": "free_sample",
		"where": "squeezed",
		"title": "Someone is giving things away",
		"text": "A volunteer in %s offers your service for free. It is popular.",
		"options":
		[
			{"label": "Hire them", "cash": -12, "anger": -10},
			{"label": "Sue for lost profit", "cash": 12, "anger": 12},
			{"label": "Ignore them", "anger": -4, "cash": -5},
		],
	},
	{
		"id": "contractor",
		"where": "growing",
		"title": "A builder owes you a favor",
		"text": "They can add floors in %s this week, if nobody visits during the work.",
		"options":
		[
			{"label": "Build over the tenants", "level": 1, "anger": 22},
			{"label": "Take the favor in cash", "cash": 16},
		],
	},
	{
		"id": "holiday",
		"where": "any",
		"title": "Employee Gratitude Day is tomorrow",
		"text": "It falls on a work day this year, as it does every year.",
		"options":
		[
			{"label": "Give the day off", "cash": -20, "anger_all": -9},
			{"label": "Send a card", "anger_all": 1},
			{"label": "Charge for the card", "cash": 12, "anger_all": 6},
		],
	},
	{
		"id": "offer",
		"where": "offer",
		"title": "An offer for %s",
		"text": "Your rival will pay well above its value for %s. The board would call it growth.",
		"options":
		[
			{"label": "Sell the district", "sell": true},
			{"label": "Refuse"},
			{"label": "Leak the offer to residents", "anger": -8, "rival_anger": 5},
		],
	},
]
const OFFER_MARKUP := 1.7
const FIRST_TURN := 2
const CHANCE := 0.85


## Returns an alert with a decision, or an empty dictionary on a quiet turn.
static func draw(state: GameState) -> Dictionary:
	if state.turn < FIRST_TURN or state.rng.randf() > CHANCE:
		return {}
	var ready: Array[Dictionary] = []
	for event in DECK:
		if event.id in state.used_events:
			continue
		var places := _places(state, event.where)
		if not places.is_empty():
			var place := places[state.rng.randi_range(0, places.size() - 1)]
			ready.append({"event": event, "place": place})
	if ready.is_empty():
		return {}
	var pick := ready[state.rng.randi_range(0, ready.size() - 1)]
	state.used_events.append(pick.event.id)
	return write(state, pick.event, pick.place)


static func can_choose(state: GameState, alert: Dictionary, option: int) -> bool:
	return state.player().cash + int(alert.options[option].get("cash", 0)) >= 0


static func choose(state: GameState, alert: Dictionary, option: int) -> void:
	var effects: Dictionary = alert.options[option]
	var district := state.districts[alert.goto]
	state.player().cash += int(effects.get("cash", 0))
	for owned in state.owned_by(state.player()):
		owned.add_anger(effects.get("anger_all", 0))
	for owned in state.owned_by(state.rival()):
		owned.add_anger(effects.get("rival_anger", 0))
	district.add_anger(effects.get("anger", 0))
	for i in int(effects.get("level", 0)):
		if district.level < Rules.MAX_LEVEL:
			Works.drop(district)
			district.upgrade()
	if effects.get("sell", false):
		state.rival().cash -= int(effects.cash)
		Actions.transfer(district, state.rival())


## Says what an option will do, so the player never has to guess.
static func describe(state: GameState, alert: Dictionary, option: int) -> String:
	var effects: Dictionary = alert.options[option]
	var parts: Array[String] = []
	var cash: int = effects.get("cash", 0)
	if cash:
		parts.append(("+$%dM" if cash > 0 else "-$%dM") % absi(cash))
	if effects.get("anger", 0):
		parts.append("%+d anger" % effects.anger)
	if effects.get("anger_all", 0):
		parts.append("%+d anger in all your districts" % effects.anger_all)
	if effects.get("rival_anger", 0):
		parts.append("%+d anger in all of %s" % [effects.rival_anger, state.rival().title()])
	if effects.get("level", 0):
		parts.append("%d level up" % effects.level)
	if effects.get("sell", false):
		parts.append("lose the district")
	return "No change" if parts.is_empty() else ", ".join(parts)


static func write(state: GameState, event: Dictionary, place: District) -> Dictionary:
	var alert := event.duplicate(true)
	alert.goto = place.index
	for field: String in ["title", "text"]:
		if "%s" in alert[field]:
			alert[field] = alert[field] % place.title()
	if event.where == "offer":
		alert.options[0].cash = _offer(state, place)
	return alert


static func _offer(state: GameState, place: District) -> int:
	return mini(roundi(Economy.value(place) * OFFER_MARKUP), state.rival().cash)


static func _places(state: GameState, where: String) -> Array[District]:
	var mine := state.owned_by(state.player())
	match where:
		"any":
			return mine
		"growing":
			# The first upgrade picks a branch and the last one needs research, so neither is free.
			return mine.filter(
				func(d: District) -> bool:
					return d.level >= Trees.FORK_LEVEL and d.level < Rules.MAX_LEVEL - 1
			)
		"angry":
			return mine.filter(func(d: District) -> bool: return d.anger >= 35)
		"squeezed":
			return mine.filter(func(d: District) -> bool: return d.tier >= 2)
		"offer":
			return mine.filter(
				func(d: District) -> bool:
					return mine.size() >= 3 and _offer(state, d) > Economy.value(d)
			)
	return mine.filter(func(d: District) -> bool: return d.industry == where)
