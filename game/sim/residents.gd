class_name Residents
extends RefCounted
## One resident speaks for each district, and their thoughts follow how it is treated.

const NAMES: Array[String] = [
	"Bisi", "Joon", "Teo", "Amara", "Marisol", "Femi", "Hana", "Dov", "Ngozi"
]
## Thoughts for each tier, from fair to hardest.
const THOUGHTS := {
	"power":
	[
		"The lights stay on all night. I had forgotten what my kitchen looks like.",
		"I do the laundry at 3 a.m. It's off-peak, and so am I.",
		"My lamp plan includes the lamp. The light is an add-on.",
		"We take turns opening the fridge. It's date night.",
	],
	"factory":
	[
		"I had a break today. I didn't know what to do with my hands.",
		"My lunch is unpaid, but at least it's short.",
		"I'm saving up for a sit-down.",
		"My contract ends when my grandson's does.",
	],
	"clinic":
	[
		"The doctor asked how I was and waited for the answer.",
		"I upgraded to the plan that includes the doctor.",
		"They paused my surgery for a word from our sponsor.",
		"I was outbid on my own kidney.",
	],
	"housing":
	[
		"My lease is a whole year. I bought a plant.",
		"I move every week, but always to the same flat.",
		"I sleep fast. Rent is by the hour.",
		"I've been in the hallway since Tuesday. The door wants a tip.",
	],
	"media":
	[
		"I watched a film today. It had an ending.",
		"The show was good. I saw nearly four minutes of it.",
		"I can't afford to mute my window.",
		"Last night I dreamed about mattresses again. Sponsored.",
	],
	"security":
	[
		"An officer found my cat. For free!",
		"I called about a break-in. They're sending a quote.",
		"My protection plan doesn't cover evenings.",
		"I was robbed by someone with a loyalty card.",
	],
}
const ON_STRIKE := "We're not working, not paying and not leaving."
const PROTESTING := "I made a sign. They charged me for the font."
const VACANT := "I live here. The brochure says nobody does."


static func resident(district: District) -> String:
	return NAMES[district.index]


static func thought(district: District) -> String:
	if district.is_vacant():
		return VACANT
	if district.anger >= Rules.STRIKE:
		return ON_STRIKE
	if district.anger >= Rules.PROTEST:
		return PROTESTING
	return THOUGHTS[district.industry][district.tier]
