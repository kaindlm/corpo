class_name People
extends RefCounted
## Everyone who can run a district or a merc team, with a line from their staff file.
## art/portraits/portraits.py makes their pictures.

const LEADERS := {
	"Ines Okafor": "Raised customer satisfaction 40% by retiring the survey.",
	"Park Dae-ho": "Answers every complaint personally. The answer is the same.",
	"Lola Vance": "Was a wedding singer. Still closes every meeting with a song.",
	"Chidi Brandt": "Believes in people, and has them itemized.",
	"Mara Quist": "Has not taken a day off since the company bought her calendar.",
	"Yusuf Adler": "Grew up in the district. Later acquired his childhood home, and the street.",
	"Seo-yeon Lim": "Promoted five times in a year. Two of the vacancies are still under review.",
	"Tunde Marsh": "Knows every resident by name, blood type and payment history.",
	"Greta Solis": "Wrote the handbook on empathy. It is 900 pages, and there is a test.",
	"Ikenna Roe": "Former park ranger. Oversaw the sale of the park.",
	"Hye-jin Castell": "Turns problems into products. Her own launches in spring.",
	"Bram Adeyemi": "Brings donuts on Fridays. They are deducted on Mondays.",
	"Nadia Fell": "Was hired to audit the district. Found it promising, and stayed.",
	"Min-jun Ortega": "Youngest manager in the region. His mother co-signs the big decisions.",
	"Folake Stern": "Has never lost a negotiation or returned a borrowed pen.",
	"Otto Balogun": "Plays the cello. Residents are billed for the concerts.",
	"Salma Reyes": "Ran a charity until it became profitable.",
	"Kwame Lindt": "Meditates for an hour each morning, and expects the same of the machines.",
}
const CAPTAINS := {
	"Captain Ruiz":
	"Thirty years in conflict resolution. Has yet to meet one that resolved itself.",
	"Captain Osei": "Sends a thank-you card after every operation.",
	"Captain Han": "Retired twice. The pension plan is one of ours.",
	"Captain Voss": "Certified in first aid, demolition and customer service.",
}


static func about(name: String) -> String:
	return LEADERS.get(name, CAPTAINS.get(name, ""))


static func portrait(name: String) -> Texture2D:
	var file := name.to_lower().replace(" ", "_").replace("-", "_")
	return load("res://assets/portraits/%s.webp" % file)
