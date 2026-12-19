extends GutTest
## Auto graphics steps down on slow frames, never up, and offers Simple board only once.


func _feed(w: QualityWatch, ms: float, seconds: float) -> Array[String]:
	var out: Array[String] = []
	var t: float = 0.0
	while t < seconds:
		var r: String = w.sample(ms)
		if r != "":
			out.append(r)
		t += ms / 1000.0
	return out


func test_fast_frames_change_nothing() -> void:
	var w: QualityWatch = QualityWatch.new()
	assert_eq(_feed(w, 16.0, 20.0), [] as Array[String])
	assert_eq(w.level, Quality.Level.HIGH)


func test_slow_frames_step_down_once_per_window() -> void:
	var w: QualityWatch = QualityWatch.new()
	var events: Array[String] = _feed(w, 25.0, 10.0)
	assert_eq(events.size(), 1)
	assert_eq(w.level, Quality.Level.BALANCED)
	_feed(w, 25.0, 10.0)
	assert_eq(w.level, Quality.Level.SAVER)


func test_first_two_seconds_are_ignored() -> void:
	var w: QualityWatch = QualityWatch.new()
	assert_eq(_feed(w, 40.0, 1.9), [] as Array[String])
	assert_eq(w.level, Quality.Level.HIGH)


func test_never_steps_up() -> void:
	var w: QualityWatch = QualityWatch.new(Quality.Level.SAVER)
	_feed(w, 8.0, 30.0)
	assert_eq(w.level, Quality.Level.SAVER)


func test_saver_offers_simple_board_once() -> void:
	var w: QualityWatch = QualityWatch.new(Quality.Level.SAVER)
	var events: Array[String] = _feed(w, 40.0, 30.0)
	assert_eq(events, ["offer"] as Array[String])
	var again: QualityWatch = QualityWatch.new(Quality.Level.SAVER, true, true)
	assert_eq(_feed(again, 40.0, 30.0), [] as Array[String])


func test_a_chosen_level_is_never_changed() -> void:
	var w: QualityWatch = QualityWatch.new(Quality.Level.HIGH, false)
	assert_eq(_feed(w, 40.0, 20.0), [] as Array[String])
	assert_eq(w.level, Quality.Level.HIGH)


func test_percentile() -> void:
	var w: QualityWatch = QualityWatch.new()
	_feed(w, 10.0, 2.0)
	for k: int in QualityWatch.WINDOW:
		w.sample(30.0 if k % 10 == 0 else 10.0)
	assert_almost_eq(w.percentile(0.9), 10.0, 0.01)
	assert_almost_eq(w.percentile(1.0), 30.0, 0.01)
