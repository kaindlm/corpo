extends RefCounted
## Finds and shows the differences between two renders of a screen.

## Renderers round colors differently, so ignore channel differences up to this size (0 to 255).
const COLOR_TOLERANCE := 12
## Share of pixels that may differ, to allow for edge smoothing on another machine.
const ALLOWED_SHARE := 0.0005
const GAP := 20


static func changed_share(before: Image, after: Image) -> float:
	if before.get_size() != after.get_size():
		return 1.0
	var changed := 0
	var a := _bytes(before)
	var b := _bytes(after)
	if a == b:
		return 0.0
	for i in range(0, a.size(), 3):
		if _differs(a, b, i):
			changed += 1
	return float(changed) / (before.get_width() * before.get_height())


## Before, after, and the after image dimmed with every changed pixel in red.
static func side_by_side(before: Image, after: Image) -> Image:
	var size := before.get_size().max(after.get_size())
	var columns := 2
	if before.get_size() == after.get_size():
		columns = 3
	var sheet := Image.create_empty(
		size.x * columns + GAP * (columns - 1), size.y, false, Image.FORMAT_RGB8
	)
	sheet.fill(Color.WHITE)
	_paste(sheet, before, 0)
	_paste(sheet, after, size.x + GAP)
	if columns == 3:
		_paste(sheet, _difference(before, after), (size.x + GAP) * 2)
	return sheet


static func _difference(before: Image, after: Image) -> Image:
	var a := _bytes(before)
	var b := _bytes(after)
	var out := PackedByteArray()
	out.resize(b.size())
	for i in range(0, b.size(), 3):
		if _differs(a, b, i):
			out[i] = 255
		else:
			for channel in 3:
				out[i + channel] = b[i + channel] >> 2
	return Image.create_from_data(
		after.get_width(), after.get_height(), false, Image.FORMAT_RGB8, out
	)


static func _differs(a: PackedByteArray, b: PackedByteArray, i: int) -> bool:
	return (
		absi(a[i] - b[i]) > COLOR_TOLERANCE
		or absi(a[i + 1] - b[i + 1]) > COLOR_TOLERANCE
		or absi(a[i + 2] - b[i + 2]) > COLOR_TOLERANCE
	)


static func _bytes(image: Image) -> PackedByteArray:
	var copy: Image = image.duplicate()
	copy.convert(Image.FORMAT_RGB8)
	return copy.get_data()


static func _paste(sheet: Image, image: Image, x: int) -> void:
	var copy: Image = image.duplicate()
	copy.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(copy, Rect2i(Vector2i.ZERO, copy.get_size()), Vector2i(x, 0))
