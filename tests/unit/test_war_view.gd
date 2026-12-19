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
