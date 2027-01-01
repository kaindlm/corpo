extends GutTest


func test_everyone_has_a_line_and_a_picture() -> void:
	for people: Dictionary in [People.LEADERS, People.CAPTAINS]:
		for person: String in people:
			assert_ne(People.about(person), "", person)
			assert_not_null(People.portrait(person), person)
