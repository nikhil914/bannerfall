extends GutTest

var war: WarDef


func before_each() -> void:
	war = load("res://data/war.tres").duplicate(true)


## Buys what it can afford and fills the field from the bench, then fights.
func _play_round(rec: RunRecord) -> void:
	var run: WarRun = rec.run
	if run.phase == WarRun.Phase.BANNER:
		rec.choose_banner(0)
	for guard: int in 10:
		var pick: int = -1
		for i: int in run.shop.size():
			if run.shop[i].cost <= run.gold:
				pick = i
				break
		if pick < 0 or rec.buy(pick) < 0:
			break
	for b: int in range(run.field_size(), run.slots.size()):
		if run.slots[b] == null:
			continue
		for f: int in run.field_size():
			if run.slots[f] == null:
				rec.move(b, f)
				break
	rec.finish_battle(run.start_battle().run_to_end())


func _snapshot(run: WarRun) -> Array:
	var slots: Array = []
	for p: Variant in run.slots:
		slots.append("" if p == null else "%s:%d" % [(p as Piece).def.id, (p as Piece).star])
	var shop: Array = []
	for u: UnitDef in run.shop:
		shop.append(u.id)
	var banners: Array = []
	for b: BannerDef in run.banners:
		banners.append(b.id)
	return [run.phase, run.round, run.lives, run.gold, run.wins, slots, shop, banners]


func test_log_rebuilds_the_same_run_after_json() -> void:
	var rec: RunRecord = RunRecord.new(war, 4242)
	for i: int in 5:
		if not rec.is_over():
			_play_round(rec)
	rec.reroll()
	var text: String = JSON.stringify(rec.to_dict())
	var back: RunRecord = RunRecord.from_dict(war, JSON.parse_string(text))
	assert_not_null(back)
	assert_eq(_snapshot(back.run), _snapshot(rec.run))
	assert_eq(back.history(), rec.history())


func test_failed_actions_are_not_logged() -> void:
	var rec: RunRecord = RunRecord.new(war, 7)
	rec.run.gold = 0
	assert_eq(rec.buy(0), -1)
	assert_false(rec.reroll())
	assert_false(rec.sell(0))
	assert_false(rec.move(0, 0))
	assert_eq(rec.actions.size(), 0)


func test_history_counts_each_fight() -> void:
	var rec: RunRecord = RunRecord.new(war, 99)
	for i: int in 3:
		_play_round(rec)
	var h: Array[bool] = rec.history()
	assert_eq(h.size(), 3)
	assert_eq(h.count(true), rec.run.wins)


func test_bad_log_is_rejected() -> void:
	assert_null(RunRecord.from_dict(war, {}))
	assert_null(RunRecord.from_dict(war, {"seed": 1, "actions": [["sell", 0]]}))
	assert_null(RunRecord.from_dict(war, {"seed": 1, "actions": [["fly"]]}))
	assert_null(RunRecord.from_dict(war, {"seed": 1, "actions": "buy"}))


func test_daily_date_is_kept() -> void:
	var rec: RunRecord = RunRecord.new(war, 5, "2026-12-17")
	var back: RunRecord = RunRecord.from_dict(war, rec.to_dict())
	assert_eq(back.daily, "2026-12-17")
