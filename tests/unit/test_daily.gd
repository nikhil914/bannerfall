extends GutTest


func test_date_string_pads() -> void:
	assert_eq(Daily.date_string({"year": 2027, "month": 1, "day": 5}), "2027-01-05")


func test_seed_is_stable_and_differs_by_date() -> void:
	assert_eq(Daily.seed_for("2026-12-17"), Daily.seed_for("2026-12-17"))
	assert_ne(Daily.seed_for("2026-12-17"), Daily.seed_for("2026-12-18"))
	assert_true(Daily.seed_for("2026-12-17") >= 0)


func test_short_date() -> void:
	assert_eq(Daily.short("2026-12-17"), "Dec 17")
	assert_eq(Daily.short("oops"), "oops")


func test_share_line() -> void:
	assert_eq(Daily.share_line("2026-12-17", 8, 10, 2, 3), "Bannerfall daily 2026-12-17: 8/10 battles, 2/3 banners")
