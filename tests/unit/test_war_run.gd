extends GutTest

var war: WarDef


func before_each() -> void:
	war = load("res://data/war.tres").duplicate(true)


func _u(id: String) -> UnitDef:
	for u: UnitDef in war.units:
		if u.id == id:
			return u
	return null


func _stock(r: WarRun, id: String) -> void:
	r.shop[0] = _u(id)


func test_buy_spends_gold_and_benches() -> void:
	var r: WarRun = WarRun.new(war, 1)
	_stock(r, "archer")
	var slot: int = r.buy(0)
	assert_false(r.is_field(slot))
	assert_eq(r.gold, war.gold_per_round - _u("archer").cost)


func test_cannot_buy_without_gold() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.gold = 0
	assert_eq(r.buy(0), -1)


func test_three_copies_merge_to_star_two() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.gold = 100
	for i: int in 3:
		r.roll_shop()
		_stock(r, "archer")
		r.buy(0)
	var stars: Array[int] = []
	for p: Variant in r.slots:
		if p != null:
			stars.append((p as Piece).star)
	assert_eq(stars, [2] as Array[int])


func test_nine_copies_make_star_three() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.gold = 100
	for i: int in 9:
		r.roll_shop()
		_stock(r, "pikeman")
		r.buy(0)
	assert_eq(r.field_count() + 0, r.field_count())
	var pieces: Array = r.slots.filter(func(p: Variant) -> bool: return p != null)
	assert_eq(pieces.size(), 1)
	assert_eq((pieces[0] as Piece).star, 3)


func test_merge_prefers_field_copy() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.gold = 100
	r.slots[2] = Piece.new(_u("archer"))
	r.slots[r.field_size()] = Piece.new(_u("archer"))
	_stock(r, "archer")
	var at: int = r.buy(0)
	assert_eq(at, 2)
	assert_eq((r.slots[2] as Piece).star, 2)


func test_buy_with_full_board_still_merges() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.gold = 100
	for i: int in r.slots.size():
		r.slots[i] = Piece.new(_u("shieldbearer"))
	r.slots[0] = Piece.new(_u("archer"))
	r.slots[1] = Piece.new(_u("archer"))
	_stock(r, "archer")
	assert_eq(r.buy(0), 0)
	assert_eq((r.slots[0] as Piece).star, 2)
	assert_null(r.slots[1])


func test_sell_refunds_value() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.slots[0] = Piece.new(_u("archer"), 2)
	var g: int = r.gold
	assert_true(r.sell(0))
	assert_eq(r.gold, g + _u("archer").cost * 3)


func test_loss_costs_a_life_and_round_moves_on() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.finish_battle(Battle.Result.LOSS)
	assert_eq(r.lives, war.lives - 1)
	assert_eq(r.round, 2)
	r.finish_battle(Battle.Result.DRAW)
	r.finish_battle(Battle.Result.LOSS)
	assert_eq(r.phase, WarRun.Phase.LOST)


func test_gold_carry_is_capped() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.gold = 50
	r.finish_battle(Battle.Result.WIN)
	assert_eq(r.gold, war.gold_carry_cap + war.gold_per_round)


func test_banner_offer_after_banner_round() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.round = war.banner_rounds[0]
	r.finish_battle(Battle.Result.WIN)
	assert_eq(r.phase, WarRun.Phase.BANNER)
	assert_eq(r.banner_offers.size(), war.banner_offer)
	assert_true(r.choose_banner(1))
	assert_eq(r.banners.size(), 1)
	assert_eq(r.phase, WarRun.Phase.SHOP)


func test_last_round_win_ends_run() -> void:
	var r: WarRun = WarRun.new(war, 1)
	r.round = war.rounds
	r.finish_battle(Battle.Result.WIN)
	assert_eq(r.phase, WarRun.Phase.WON)
	assert_eq(r.stars(), 3)


func test_enemy_spends_budget_and_is_stable() -> void:
	var r: WarRun = WarRun.new(war, 7)
	for round: int in range(1, war.rounds + 1):
		var e: Array = r.enemy_for_round(round)
		var spent: int = 0
		for p: Variant in e:
			if p != null:
				spent += (p as Piece).value()
		assert_lte(spent, war.budgets[round - 1])
		assert_gt(spent, 0)
		var again: Array = r.enemy_for_round(round)
		for i: int in e.size():
			assert_eq(e[i] == null, again[i] == null)


## A plain bot: buy what it can afford, fill the field front for melee and back for the rest.
func _bot_run(seed: int) -> WarRun:
	var r: WarRun = WarRun.new(war, seed)
	while r.phase == WarRun.Phase.SHOP or r.phase == WarRun.Phase.BANNER:
		if r.phase == WarRun.Phase.BANNER:
			r.choose_banner(0)
			continue
		var bought: bool = true
		while bought:
			bought = false
			for i: int in r.shop.size():
				if r.gold >= r.shop[i].cost and r.buy(i) >= 0:
					bought = true
					break
		for i: int in range(r.field_size(), r.slots.size()):
			var p: Piece = r.slots[i]
			if p == null:
				continue
			for row: int in ([0, 1] if p.def.front else [1, 0]):
				var placed: bool = false
				for c: int in war.cols:
					if r.slots[row * war.cols + c] == null:
						r.move(i, row * war.cols + c)
						placed = true
						break
				if placed:
					break
		r.finish_battle(r.start_battle().run_to_end())
	return r


func test_bot_wins_some_but_not_all_runs() -> void:
	var won: int = 0
	var rounds: int = 0
	for s: int in 30:
		var r: WarRun = _bot_run(s)
		if r.phase == WarRun.Phase.WON:
			won += 1
		rounds += r.round
	gut.p("bot won %d of 30, avg round %.1f" % [won, rounds / 30.0])
	assert_gt(won, 3)
	assert_lt(won, 30)
