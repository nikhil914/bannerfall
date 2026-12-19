extends GutTest
## Streak, daily goals, looks, achievements, history, codex and the save they live in.

var war: WarDef = load("res://data/war.tres")


func _days(state: Dictionary, dates: Array) -> Dictionary:
	for d: Variant in dates:
		state = Streak.on_daily_done(state, str(d))["state"]
	return state


func test_streak_counts_days_in_a_row() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-01", "2026-12-02", "2026-12-03"])
	assert_eq(int(s["current"]), 3)
	assert_eq(int(s["best"]), 3)
	assert_eq(int(s["days"]), 3)


func test_streak_crosses_month_and_year_ends() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-30", "2026-12-31", "2027-01-01"])
	assert_eq(int(s["current"]), 3)
	s = _days(Streak.empty(), ["2028-02-28", "2028-02-29", "2028-03-01"])
	assert_eq(int(s["current"]), 3)


func test_same_day_counts_once() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-01", "2026-12-01"])
	assert_eq(int(s["current"]), 1)
	assert_eq(int(s["days"]), 1)


func test_a_missed_day_uses_a_freeze() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-01", "2026-12-02"])
	var res: Dictionary = Streak.on_daily_done(s, "2026-12-04")
	assert_eq(str(res["note"]), "freeze")
	s = res["state"]
	assert_eq(int(s["current"]), 3)
	assert_eq(int(s["freezes"]), 1)


func test_too_many_missed_days_restart_but_keep_best_and_days() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04"])
	var res: Dictionary = Streak.on_daily_done(s, "2026-12-09")
	assert_eq(str(res["note"]), "restart")
	s = res["state"]
	assert_eq(int(s["current"]), 1)
	assert_eq(int(s["best"]), 4)
	assert_eq(int(s["days"]), 5)
	assert_eq(int(s["freezes"]), 2)


func test_freezes_refill_after_seven_days_played() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-01", "2026-12-04"])
	assert_eq(int(s["freezes"]), 0)
	s = _days(s, ["2026-12-05", "2026-12-06", "2026-12-07", "2026-12-08", "2026-12-09"])
	assert_eq(int(s["freezes"]), 1)
	assert_lte(int(s["freezes"]), Streak.MAX_FREEZES)


func test_clock_moved_back_never_adds_or_breaks() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-10", "2026-12-11"])
	var res: Dictionary = Streak.on_daily_done(s, "2026-12-05")
	assert_eq(str(res["note"]), "earlier")
	assert_eq(int(res["state"]["current"]), 2)
	assert_eq(int(res["state"]["days"]), 2)
	res = Streak.on_daily_done(res["state"], "2026-12-12")
	assert_eq(int(res["state"]["current"]), 3)


func test_time_zone_change_repeating_a_date_is_harmless() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-10", "2026-12-11", "2026-12-11", "2026-12-12"])
	assert_eq(int(s["current"]), 3)


func test_streak_on_a_later_day_without_play() -> void:
	var s: Dictionary = _days(Streak.empty(), ["2026-12-01", "2026-12-02"])
	assert_eq(Streak.current_on(s, "2026-12-03"), 2)
	assert_eq(Streak.current_on(s, "2026-12-05"), 2)
	assert_eq(Streak.current_on(s, "2026-12-06"), 0)
	assert_eq(Streak.current_on(Streak.empty(), "2026-12-06"), 0)


func test_goals_are_the_same_for_a_date_and_differ_by_date() -> void:
	var a: Dictionary = DailyGoals.for_date({}, "2026-12-19")
	var b: Dictionary = DailyGoals.for_date({}, "2026-12-19")
	assert_eq(a["ids"], b["ids"])
	assert_eq((a["ids"] as Array).size(), 3)
	var differs: bool = false
	for k: int in 1:
		differs = differs or DailyGoals.for_date({}, "2026-12-20")["ids"] != a["ids"]
	var any: bool = false
	for d: int in range(1, 20):
		any = any or DailyGoals.for_date({}, "2026-12-%02d" % d)["ids"] != a["ids"]
	assert_true(any)


func test_goal_progress_and_all_done() -> void:
	var g: Dictionary = {"date": "x", "ids": ["hire", "banner", "war"], "progress": {}, "swapped": false, "all_done": false}
	for k: int in 9:
		g = DailyGoals.note(g, "hire")["state"]
	var r: Dictionary = DailyGoals.note(g, "hire")
	assert_eq(r["done"], ["hire"])
	g = DailyGoals.note(r["state"], "banner")["state"]
	r = DailyGoals.note(g, "war")
	assert_true(bool(r["all_done"]))
	r = DailyGoals.note(r["state"], "war")
	assert_false(bool(r["all_done"]))


func test_one_free_swap_a_day_and_no_swap_of_done_goals() -> void:
	var g: Dictionary = DailyGoals.for_date({}, "2026-12-19")
	var before: Array = (g["ids"] as Array).duplicate()
	assert_true(DailyGoals.can_swap(g, 0))
	g = DailyGoals.swap(g, 0)
	assert_ne(g["ids"][0], before[0])
	assert_false((g["ids"] as Array).slice(1).has(g["ids"][0]))
	assert_false(DailyGoals.can_swap(g, 1))
	var next_day: Dictionary = DailyGoals.for_date(g, "2026-12-20")
	assert_false(bool(next_day["swapped"]))


func test_star2_goal_needs_a_two_star_merge() -> void:
	var g: Dictionary = {"date": "x", "ids": ["star2", "hire", "war"], "progress": {}}
	g = DailyGoals.note(g, "merge", 1, 1)["state"]
	assert_false(DailyGoals.is_done(g, "star2"))
	g = DailyGoals.note(g, "merge", 1, 2)["state"]
	assert_true(DailyGoals.is_done(g, "star2"))


func test_every_goal_has_text_and_a_target() -> void:
	for id: String in DailyGoals.POOL:
		assert_true(Strings.GOALS.has(id), id)
		assert_between(DailyGoals.target(id), 1, 10)


func test_looks_unlock_only_by_their_condition() -> void:
	var st: Dictionary = {"rounds_won": 14}
	assert_false(Collection.is_unlocked(st, "field_autumn"))
	st["rounds_won"] = 15
	assert_true(Collection.is_unlocked(st, "field_autumn"))
	assert_true(Collection.owns({}, "field", "spring"))
	assert_false(Collection.owns({}, "field", "snow"))
	var eq: Dictionary = Collection.equipped({}, {"field": "snow", "paint": "bronze"})
	assert_eq(eq["field"], "spring")
	assert_eq(eq["paint"], "clay")
	for id: String in Collection.ITEMS:
		assert_true(Strings.LOOK_NAMES.has(id), id)
		assert_true(Strings.LOOK_HOW.has(id), id)
	assert_between(Collection.ITEMS.size(), 6, 10)


func test_next_look_is_the_closest() -> void:
	var n: Dictionary = Collection.next_goal({"rounds_won": 14, "wars": 1})
	assert_eq(n["id"], "field_autumn")
	assert_eq(int(n["have"]), 14)


func test_achievements() -> void:
	assert_between(Achievements.DEFS.size(), 12, 20)
	for id: String in Achievements.DEFS:
		assert_true(Strings.ACHIEVEMENTS.has(id), id)
	var got: Array[String] = Achievements.newly({"rounds_won": 9}, {"rounds_won": 10})
	assert_eq(got, ["battles_10"] as Array[String])


func test_history_keeps_the_last_twenty_newest_first() -> void:
	var h: Array = []
	for k: int in 25:
		h = History.add(h, {"seed": k})
	assert_eq(h.size(), 20)
	assert_eq(int(h[0]["seed"]), 24)
	assert_eq(int(h[19]["seed"]), 5)


func test_codex_keeps_best_star_and_war() -> void:
	var c: Dictionary = Codex.after_war({}, {"archer": 2}, 6)
	c = Codex.after_war(c, {"archer": 1, "mender": 3}, 4)
	assert_eq(int(c["archer"]["star"]), 2)
	assert_eq(int(c["archer"]["best_war"]), 6)
	assert_eq(int(c["mender"]["star"]), 3)


func test_progress_counts_a_war_and_its_daily() -> void:
	var save: Dictionary = {}
	Progress.apply(save, "hire", {"id": "archer"}, "2026-12-19")
	Progress.apply(save, "merge", {"star": 3}, "2026-12-19")
	Progress.apply(save, "battle", {"won": true, "round": 5, "units": 2, "lost_units": 0, "full_front": false}, "2026-12-19")
	var lines: Array[Dictionary] = Progress.apply(save, "war", {"won": true, "wins": 9, "stars": 3, "daily": "2026-12-19", "seed": 11, "stars_seen": {"archer": 3}}, "2026-12-19")
	var st: Dictionary = Progress.stats(save)
	assert_eq(int(st["hires"]), 1)
	assert_eq(int(st["star3"]), 1)
	assert_eq(int(st["rounds_won"]), 1)
	assert_eq(int(st["small_wins"]), 1)
	assert_eq(int(st["wars_won"]), 1)
	assert_eq(int(st["perfect_wars"]), 1)
	assert_eq(int(st["dailies"]), 1)
	assert_eq(int(st["days"]), 1)
	assert_eq(int(save["streak"]["current"]), 1)
	assert_eq((save["history"] as Array).size(), 1)
	assert_eq(Progress.favourite(st), "archer")
	var kinds: Array = []
	for l: Dictionary in lines:
		kinds.append(l["kind"])
	assert_true(kinds.has("look"))
	assert_true(kinds.has("achievement"))
	assert_true(Collection.is_unlocked(st, "paint_bronze"))
	assert_true(Collection.is_unlocked(st, "base_gold"))


func test_practice_war_does_not_touch_the_daily() -> void:
	var save: Dictionary = {}
	Progress.apply(save, "war", {"won": false, "wins": 3, "stars": 0, "daily": "", "practice": "2026-12-18", "seed": 5}, "2026-12-19")
	assert_eq(int(Progress.stats(save)["dailies"]), 0)
	assert_false(save.has("streak"))


func test_a_1_1_0_save_loads_and_gets_defaults() -> void:
	var old: Dictionary = {
		"version": 1, "stars": {}, "sound": true, "haptics": true, "tips": ["buy", "place"],
		"records": {"played": 4, "won": 1, "best_wins": 10, "best_stars": 2}, "best_wins": 10,
		"daily": {"2026-12-17": {"wins": 6, "stars": 0, "won": false}},
		"run": {"seed": 99, "daily": "", "actions": [["buy", 0], ["buy", 0]]},
		"battle_speed": 1, "text_scale": 1, "reduce_motion": false,
	}
	var rec: RunRecord = RunRecord.from_dict(war, old["run"])
	assert_not_null(rec)
	assert_eq(rec.practice, "")
	assert_eq(int(Records.from_save(old)["played"]), 4)
	assert_eq(int(Progress.stats(old)["wars"]), 0)
	assert_eq(int(Streak.from_save(old.get("streak"))["freezes"]), Streak.MAX_FREEZES)
	assert_eq(Quality.resolve(int(old.get(Quality.NAMES_KEY, Quality.Level.AUTO)), int(old.get(Quality.AUTO_KEY, Quality.Level.HIGH))), Quality.Level.HIGH)
	assert_eq(Collection.equipped(Progress.stats(old), old.get("looks_on", {}) as Dictionary), Looks.DEFAULTS)
	var goals: Dictionary = DailyGoals.for_date(old.get("goals"), "2026-12-19")
	assert_eq((goals["ids"] as Array).size(), 3)
	# Progress on the old save keeps every old key.
	Progress.apply(old, "hire", {"id": "archer"}, "2026-12-19")
	assert_eq(int(old["records"]["played"]), 4)
	assert_eq((old["tips"] as Array).size(), 2)
	assert_true((old["daily"] as Dictionary).has("2026-12-17"))


func test_stars_seen_rebuild_from_the_log() -> void:
	var rec: RunRecord = RunRecord.new(war, 31337)
	for k: int in 6:
		rec.buy(0)
	var back: RunRecord = RunRecord.from_dict(war, rec.to_dict())
	assert_eq(back.stars_seen, rec.stars_seen)


func test_past_dailies_are_the_seven_days_before() -> void:
	var d: Array[String] = load("res://main.gd").past_dates("2027-01-03", 7)
	assert_eq(d.size(), 7)
	assert_eq(d[0], "2027-01-02")
	assert_eq(d[2], "2026-12-31")
