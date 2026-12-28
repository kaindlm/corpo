extends SceneTree
## Renders the billboards in assets/ads/. Each ad is a corp's colors with an industry's copy.
## Run: xvfb-run -a godot --path . --rendering-method gl_compatibility -s res://art/textures/ads.gd

const SIZE := Vector2i(256, 1024)
const FONT := "res://art/textures/barlow_semi_condensed_semibold.ttf"
const INK := Color(1, 1, 1)
const GOLD := Color(1, 0.93, 0.35)
const PALETTES := {
	"lagoon": [Color(1, 0.2, 0.72), Color(0.24, 0.12, 0.44), Color(0.72, 0.1, 0.6)],
	"bridge": [Color(0.0, 0.66, 0.85), Color(0.05, 0.17, 0.4), Color(0.0, 0.48, 0.6)],
	"nobody": [Color(0.3, 0.29, 0.36), Color(0.17, 0.16, 0.22), Color(0.3, 0.29, 0.36)],
}
## Three bands of lines: the product, the price and the catch.
const COPY := {
	"power": [["LIGHT", "PLUS"], ["$4", "A LUMEN"], ["DARK IS", "ALSO", "BILLABLE"]],
	"factory": [["NOW", "HIRING"], ["40", "YEAR", "SHIFTS"], ["QUITTING", "SOLD", "OUT"]],
	"clinic": [["GET", "WELL"], ["$99", "A PULSE"], ["OR GET", "WELL", "SOON"]],
	"housing": [["LIVE", "HERE"], ["$9", "A DOOR"], ["LEAVING", "COSTS", "EXTRA"]],
	"media": [["WATCH", "MORE"], ["$2", "TO MUTE"], ["BLINKING", "COUNTS AS", "SKIPPING"]],
	"security": [["FEEL", "SAFE"], ["$30", "A CALL"], ["WE KNOW", "WHERE", "YOU LIVE"]],
	"lot": [["LAND", "FOR", "SALE"], ["VIEWS", "PENDING"], ["PREVIOUS", "OWNERS", "INCLUDED"]],
}
const BANDS := [[0, 400], [400, 270], [670, 354]]


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	var stage := SubViewport.new()
	stage.size = SIZE
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	for corp: String in PALETTES:
		for product: String in COPY:
			if product == "lot" and corp != "nobody":
				continue
			var ad := _draw_ad(PALETTES[corp], COPY[product])
			stage.add_child(ad)
			for i in 3:
				await process_frame
			var image := stage.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.save_png("res://assets/ads/%s_%s.png" % [corp, product])
			ad.free()
	quit()


func _draw_ad(palette: Array, copy: Array) -> Control:
	var ad := Control.new()
	ad.size = SIZE
	for i in BANDS.size():
		var band := ColorRect.new()
		band.color = palette[i]
		band.position.y = BANDS[i][0]
		band.size = Vector2(SIZE.x, BANDS[i][1])
		ad.add_child(band)
		_fill(band, copy[i], GOLD if i == 1 else INK)
	return ad


## Sets every line as wide as the panel, within reason.
func _fill(band: ColorRect, lines: Array, color: Color) -> void:
	var font := FontFile.new()
	font.load_dynamic_font(FONT)
	var heights: Array[int] = []
	var tallest := int(band.size.y * 0.86 / lines.size() / 0.86)
	for line: String in lines:
		var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
		heights.append(mini(int(100 * (SIZE.x - 36) / width), tallest))
	var total := 0.0
	for height in heights:
		total += height * 0.86
	var y := (band.size.y - total) / 2
	for i in lines.size():
		var label := Label.new()
		label.text = lines[i]
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", heights[i])
		label.add_theme_color_override("font_color", color)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(0, y - heights[i] * 0.17)
		label.size.x = SIZE.x
		band.add_child(label)
		y += heights[i] * 0.86
