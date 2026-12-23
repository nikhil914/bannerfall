extends GutTest
## Switching Graphics between the 3D field and Simple board keeps the run exactly as it was.

var war: WarDef = load("res://data/war.tres")
var _saved: Variant


func before_each() -> void:
	_saved = Save.get_value(Quality.NAMES_KEY, null)


func after_each() -> void:
	if _saved == null:
		Save.data.erase(Quality.NAMES_KEY)
	else:
		Save.data[Quality.NAMES_KEY] = _saved


func test_simple_board_switch_keeps_the_run() -> void:
	Save.data[Quality.NAMES_KEY] = Quality.Level.HIGH
	var rec: RunRecord = RunRecord.new(war, 777)
	rec.buy(0)
	rec.buy(0)
	rec.move(war.cols * war.rows, 0)
	var before: Dictionary = rec.to_dict()
	var view: WarView = WarView.new()
	view.setup(rec)
	view.size = Vector2(1008, 1700)
	add_child_autofree(view)
	await wait_process_frames(2)
	assert_true(view.stage() is WarStage3D)
	Save.data[Quality.NAMES_KEY] = Quality.Level.SIMPLE
	view.rebuild_stage()
	await wait_process_frames(2)
	assert_true(view.stage() is WarStage2D)
	assert_eq(rec.to_dict(), before)
	Save.data[Quality.NAMES_KEY] = Quality.Level.AUTO
	view.rebuild_stage()
	await wait_process_frames(2)
	assert_true(view.stage() is WarStage3D)
	assert_eq(rec.to_dict(), before)
	assert_eq(view.stage().run, rec.run)


func test_quality_levels() -> void:
	assert_eq(Quality.resolve(Quality.Level.AUTO, Quality.Level.BALANCED), Quality.Level.BALANCED)
	assert_eq(Quality.resolve(Quality.Level.AUTO, 99), Quality.Level.SAVER)
	assert_eq(Quality.resolve(Quality.Level.SIMPLE, Quality.Level.HIGH), Quality.Level.SIMPLE)
	assert_false(bool(Quality.params(Quality.Level.SAVER)["shadows"]))
	assert_true(bool(Quality.params(Quality.Level.HIGH)["shadows"]))


## The action row stays above the system bar while the dock reaches the screen edge.
func test_actions_stay_in_the_safe_area() -> void:
	Ui.safe_override = Vector4(0, 100, 0, 90)
	var main: Control = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	main.call("_new_campaign")
	await wait_process_frames(3)
	var lowest: float = 0.0
	var highest: float = INF
	for n: Node in main.find_children("*", "Button", true, false):
		var b: Button = n as Button
		if b.is_visible_in_tree() and b.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			lowest = maxf(lowest, b.get_global_rect().end.y)
			highest = minf(highest, b.get_global_rect().position.y)
			assert_gte(minf(b.size.x, b.size.y), float(Ui.MIN_TOUCH), b.accessibility_name)
	assert_lte(lowest, main.size.y - 90.0)
	assert_gte(highest, 100.0)
	Ui.safe_override = Vector4(-1, -1, -1, -1)
