extends GutTest

const Compare := preload("res://tools/screen_diff.gd")


func _image(color: Color, size := Vector2i(100, 100)) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image


func test_identical_images_have_no_changes() -> void:
	assert_eq(Compare.changed_share(_image(Color.RED), _image(Color.RED)), 0.0)


func test_small_color_differences_are_ignored() -> void:
	var share := Compare.changed_share(_image(Color8(100, 100, 100)), _image(Color8(110, 100, 100)))
	assert_eq(share, 0.0)


func test_changed_area_is_measured() -> void:
	var after := _image(Color.BLACK)
	after.fill_rect(Rect2i(0, 0, 10, 10), Color.WHITE)
	assert_almost_eq(Compare.changed_share(_image(Color.BLACK), after), 0.01, 0.0001)
	assert_gt(Compare.changed_share(_image(Color.BLACK), after), Compare.ALLOWED_SHARE)


func test_different_sizes_count_as_changed() -> void:
	var share := Compare.changed_share(_image(Color.RED), _image(Color.RED, Vector2i(50, 100)))
	assert_eq(share, 1.0)


func test_side_by_side_marks_changes_in_red() -> void:
	var after := _image(Color.BLACK)
	after.set_pixel(5, 5, Color.WHITE)
	var sheet := Compare.side_by_side(_image(Color.BLACK), after)
	assert_eq(sheet.get_width(), 340)
	assert_eq(sheet.get_pixel(245, 5), Color.RED)
	assert_eq(sheet.get_pixel(125, 5), Color.WHITE)
