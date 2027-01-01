class_name Icons
extends RefCounted
## Which color an icon takes, and which one stands for anger. art/icons/icons.py draws them in
## white.

## Icons for controls, which take the color of the text beside them. All others stand out from it in
## the corp's color.
const SIGNS: Array[String] = ["check", "close", "menu", "more", "music", "restart"]


## The color for an icon beside text of this color.
static func tint(texture: Texture2D, color: Color) -> Color:
	if texture == null or texture.resource_path.get_file().get_basename() in SIGNS:
		return color
	return Look.me if color == Look.text else color


## The flame grows once people strike.
static func anger(amount: int) -> String:
	return "rage" if amount >= Rules.STRIKE else "anger"


static func anger_tint(amount: int) -> Color:
	return Look.anger_color(amount) if amount >= Rules.PROTEST else Look.me
