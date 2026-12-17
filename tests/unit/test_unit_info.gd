extends GutTest

var war: WarDef


func before_each() -> void:
	war = load("res://data/war.tres").duplicate(true)


func test_every_role_has_a_name_and_line() -> void:
	assert_eq(Strings.ROLE_NAMES.size(), UnitDef.Role.size())
	assert_eq(UnitInfo.ROLE_LINES.size(), UnitDef.Role.size())


func test_stats_scale_with_stars() -> void:
	var u: UnitDef = war.units[0]
	var one: Dictionary = UnitInfo.stats(war, u, 1)
	var two: Dictionary = UnitInfo.stats(war, u, 2)
	assert_eq(int(one["hp"]), int(round(u.hp)))
	assert_eq(int(two["hp"]), int(round(u.hp * war.star_mult)))
	assert_eq(int(two["reach"]), u.reach)


func test_slot_names() -> void:
	var u: UnitDef = war.units[0]
	assert_eq(UnitInfo.slot_name(war, 0, war.cols * war.rows, null), "Bench, place 1: empty")
	assert_eq(UnitInfo.slot_name(war, 0, 1, null), "Your front row, column 2: empty")
	var spoken: String = UnitInfo.slot_name(war, 1, war.cols, Piece.new(u, 2))
	assert_string_starts_with(spoken, "Enemy back row, column 1: " + u.title)
	assert_string_contains(spoken, "2 stars")
