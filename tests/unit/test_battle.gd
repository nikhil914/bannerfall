extends GutTest

var war: WarDef


func before_each() -> void:
	war = load("res://data/war.tres").duplicate(true)


func _u(id: String) -> UnitDef:
	for u: UnitDef in war.units:
		if u.id == id:
			return u
	return null


func _side(entries: Dictionary) -> Array:
	var out: Array = []
	out.resize(war.cols * war.rows)
	for slot: int in entries:
		var e: Variant = entries[slot]
		out[slot] = Piece.new(_u(e)) if e is String else e
	return out


func _f(b: Battle, side: int, col: int, row: int) -> Battle.Fighter:
	for f: Battle.Fighter in b.fighters:
		if f.side == side and f.col == col and f.row == row:
			return f
	return null


func test_empty_enemy_wins_at_once() -> void:
	var b: Battle = Battle.new(war, _side({0: "archer"}), _side({}), [] as Array[BannerDef])
	assert_eq(b.result, Battle.Result.WIN)


func test_melee_in_back_cannot_reach_until_front_falls() -> void:
	var b: Battle = Battle.new(war, _side({0: "archer", 4: "shieldbearer"}), _side({0: "shieldbearer"}), [] as Array[BannerDef])
	var back: Battle.Fighter = _f(b, 0, 0, 1)
	var foe: Battle.Fighter = _f(b, 1, 0, 0)
	assert_false(b.can_reach(back, foe))
	_f(b, 0, 0, 0).alive = false
	assert_true(b.can_reach(back, foe), "back row steps up")


func test_targets_nearest_column_in_front() -> void:
	var b: Battle = Battle.new(war, _side({1: "archer"}), _side({0: "shieldbearer", 2: "shieldbearer", 5: "archer"}), [] as Array[BannerDef])
	var t: Battle.Fighter = b.pick_target(_f(b, 0, 1, 0))
	assert_eq(t.row, 0)
	assert_eq(t.col, 0)


func test_shade_goes_for_back_row() -> void:
	var b: Battle = Battle.new(war, _side({1: "shade"}), _side({1: "shieldbearer", 5: "archer"}), [] as Array[BannerDef])
	var t: Battle.Fighter = b.pick_target(_f(b, 0, 1, 0))
	assert_eq(t.row, 1)


func test_splash_hits_neighbours() -> void:
	var b: Battle = Battle.new(war, _side({4: "ember_mage"}), _side({0: "shieldbearer", 1: "shieldbearer", 3: "shieldbearer"}), [] as Array[BannerDef])
	var mage: Battle.Fighter = _f(b, 0, 0, 1)
	mage.timer = 0.0
	b.step()
	assert_lt(_f(b, 1, 0, 0).hp, _f(b, 1, 0, 0).max_hp)
	assert_lt(_f(b, 1, 1, 0).hp, _f(b, 1, 1, 0).max_hp)
	assert_eq(_f(b, 1, 3, 0).hp, _f(b, 1, 3, 0).max_hp)


func test_pierce_hits_unit_behind() -> void:
	var b: Battle = Battle.new(war, _side({0: "pikeman"}), _side({0: "shieldbearer", 4: "archer"}), [] as Array[BannerDef])
	_f(b, 0, 0, 0).timer = 0.0
	b.step()
	assert_lt(_f(b, 1, 0, 1).hp, _f(b, 1, 0, 1).max_hp)


func test_mender_heals_lowest_ally() -> void:
	var b: Battle = Battle.new(war, _side({0: "shieldbearer", 4: "mender"}), _side({3: "shieldbearer"}), [] as Array[BannerDef])
	var tank: Battle.Fighter = _f(b, 0, 0, 0)
	tank.hp = 50.0
	_f(b, 0, 0, 1).timer = 0.0
	b.step()
	assert_gt(tank.hp, 50.0)


func test_star_scales_stats() -> void:
	var b: Battle = Battle.new(war, _side({0: Piece.new(_u("archer"), 2)}), _side({1: "archer"}), [] as Array[BannerDef])
	assert_almost_eq(_f(b, 0, 0, 0).max_hp, _u("archer").hp * war.star_mult, 0.01)


func test_banner_buffs_matching_role_only() -> void:
	var banners: Array[BannerDef] = []
	for bd: BannerDef in war.banners:
		if bd.id == "iron_wall":
			banners.append(bd)
	var b: Battle = Battle.new(war, _side({0: "shieldbearer", 4: "archer"}), _side({1: "archer"}), banners)
	assert_almost_eq(_f(b, 0, 0, 0).max_hp, _u("shieldbearer").hp * 1.25, 0.01)
	assert_almost_eq(_f(b, 0, 0, 1).max_hp, _u("archer").hp, 0.01)


func test_same_fight_same_outcome() -> void:
	var p: Array = _side({0: "shieldbearer", 1: "pikeman", 4: "archer", 5: "ember_mage"})
	var e: Array = _side({0: "shieldbearer", 2: "shade", 5: "mender", 6: "archer"})
	var a: Battle = Battle.new(war, p, e, [] as Array[BannerDef])
	var b: Battle = Battle.new(war, p, e, [] as Array[BannerDef])
	assert_eq(a.run_to_end(), b.run_to_end())
	assert_almost_eq(a.time, b.time, 0.0001)


func test_time_cap_is_a_draw() -> void:
	war.time_cap = 0.2
	var b: Battle = Battle.new(war, _side({0: "shieldbearer"}), _side({0: "shieldbearer"}), [] as Array[BannerDef])
	assert_eq(b.run_to_end(), Battle.Result.DRAW)
