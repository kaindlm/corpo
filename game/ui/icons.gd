class_name Icons
extends RefCounted
## Which icons take a color, and which one stands for anger. art/icons/icons.py draws them.

## Plain white outlines that take the color of the text. All others are pictures with their own
## colors.
const SIGNS: Array[String] = ["check", "close", "menu", "more", "music", "restart"]
const DIMMED := Color(1, 1, 1, 0.6)


## What to color an icon with. Pictures only fade, when "color" is the quiet one.
static func tint(texture: Texture2D, color: Color) -> Color:
	if texture == null or texture.resource_path.get_file().get_basename() in SIGNS:
		return color
	return DIMMED if color == Look.quiet else Color.WHITE


## The flame grows once people strike.
static func anger(amount: int) -> String:
	return "rage" if amount >= Rules.STRIKE else "anger"
