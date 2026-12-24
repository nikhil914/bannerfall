extends GutTest
## The merge highlight only reports what the rules would do, and never touches the run.

var war: WarDef = load("res://data/war.tres")


func _run_with(copies: int, star: int = 1) -> WarRun:
	var run: WarRun = WarRun.new(war, 11)
	run.shop.assign([war.units[0], war.units[1]])
	for i: int in copies:
		run.slots[i] = Piece.new(war.units[0], star)
	return run


func test_two_copies_complete_a_merge() -> void:
	assert_false(MergeHint.completes(_run_with(1), war.units[0]))
	var run: WarRun = _run_with(2)
	assert_true(MergeHint.completes(run, war.units[0]))
	assert_false(MergeHint.completes(run, war.units[1]))
	assert_eq(MergeHint.ready_slots(run), [0, 1] as Array[int])
	assert_eq((run.slots[run.buy(0)] as Piece).star, 2, "the hinted card does merge")


func test_higher_stars_do_not_count() -> void:
	assert_true(MergeHint.ready_slots(_run_with(2, 2)).is_empty())


func test_no_highlight_without_gold() -> void:
	var run: WarRun = _run_with(2)
	run.gold = war.units[0].cost - 1
	assert_true(MergeHint.ready_slots(run).is_empty())


func test_hint_leaves_the_run_alone() -> void:
	var a: WarRun = WarRun.new(war, 99)
	var b: WarRun = WarRun.new(war, 99)
	for k: int in 5:
		MergeHint.ready_slots(a)
	a.reroll()
	b.reroll()
	assert_eq(a.shop, b.shop)
