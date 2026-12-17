extends GutTest


func test_after_war_counts_plays_and_wins() -> void:
	var out: Dictionary = Records.after_war(Records.empty(), {}, 10, 3, true, "")
	var r: Dictionary = out["records"]
	assert_eq(int(r["played"]), 1)
	assert_eq(int(r["won"]), 1)
	assert_eq(int(r["best_wins"]), 10)
	assert_true(bool(out["new_best"]))
	out = Records.after_war(r, out["daily"], 4, 0, false, "")
	assert_eq(int(out["records"]["played"]), 2)
	assert_eq(int(out["records"]["won"]), 1)
	assert_eq(int(out["records"]["best_wins"]), 10)
	assert_false(bool(out["new_best"]))


func test_daily_result_is_kept_once() -> void:
	var out: Dictionary = Records.after_war(Records.empty(), {}, 6, 0, false, "2026-12-17")
	out = Records.after_war(out["records"], out["daily"], 10, 3, true, "2026-12-17")
	assert_eq(int(out["daily"]["2026-12-17"]["wins"]), 6)


func test_from_save_reads_old_best_key() -> void:
	var r: Dictionary = Records.from_save({"best_wins": 7})
	assert_eq(int(r["best_wins"]), 7)
	assert_eq(int(r["played"]), 0)
	r = Records.from_save({"best_wins": 3, "records": {"played": 2, "won": 1, "best_wins": 8, "best_stars": 2}})
	assert_eq(int(r["best_wins"]), 8)
	assert_eq(int(r["played"]), 2)
