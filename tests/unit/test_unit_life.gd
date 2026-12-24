extends GutTest
## Units move while they stand, never in step, never out of their place, and not at all with
## reduce motion.

const PLACES: int = 24

var war: WarDef = load("res://data/war.tres")
var look: VisualDef = Quality.visuals()
var _saved: Variant


func before_each() -> void:
	_saved = Save.get_value("reduce_motion", null)
	Save.data["reduce_motion"] = false


func after_each() -> void:
	if _saved == null:
		Save.data.erase("reduce_motion")
	else:
		Save.data["reduce_motion"] = _saved


func _stage(run: WarRun) -> WarStage3D:
	var s: WarStage3D = WarStage3D.new()
	s.run = run
	s.size = Vector2(1008, 1180)
	add_child_autofree(s)
	return s


func _full_run() -> WarRun:
	var run: WarRun = WarRun.new(war, 4242)
	for i: int in run.slots.size():
		run.slots[i] = Piece.new(war.units[i % war.units.size()], 1)
	return run


func test_every_unit_has_its_parts() -> void:
	for u: UnitDef in war.units:
		assert_true(UnitLife.PARTS.has(u.id), u.id)


## The eyes in the table lie on the dark eyes of the picture, or a blink would smear the face.
func test_eyes_are_where_the_picture_has_them() -> void:
	for u: UnitDef in war.units:
		var img: Image = UnitPicture.texture(u).get_image()
		var e: Vector4 = UnitLife.PARTS[u.id]["eyes"]
		for at: Vector2 in [Vector2(e.x, e.y), Vector2(e.z, e.w)]:
			var p: Vector2i = Vector2i(at * UnitPicture.SIZE)
			assert_lt(img.get_pixelv(p + Vector2i(0, 4)).get_luminance(), 0.25, u.id)
			assert_gt(img.get_pixelv(p + Vector2i(0, 15)).get_luminance(), 0.35, "%s cheek" % u.id)


func test_standing_stays_small_and_everyone_acts_and_blinks() -> void:
	var p: UnitLife.Pose = UnitLife.Pose.new()
	for seed: int in PLACES:
		var acted: float = 0.0
		var shut: float = 0.0
		for k: int in 900:
			UnitLife.stand(p, k / 30.0, seed, look, 1.0, 1.0)
			acted = maxf(acted, p.act)
			shut = maxf(shut, p.blink)
			if absf(p.lean) > 0.05 or absf(p.head.z) > 0.15 or absf(p.head.x) > 0.05 or absf(p.act) > 1.15:
				fail_test("place %d moves too far at %.2f" % [seed, k / 30.0])
				return
		assert_gt(acted, 0.9, "place %d acts" % seed)
		assert_gt(shut, 0.8, "place %d blinks" % seed)


func test_neighbours_are_not_in_step() -> void:
	var a: UnitLife.Pose = UnitLife.Pose.new()
	var b: UnitLife.Pose = UnitLife.Pose.new()
	for seed: int in PLACES - 1:
		var apart: float = 0.0
		for k: int in 60:
			UnitLife.stand(a, k / 20.0, seed, look, 1.0, 1.0)
			UnitLife.stand(b, k / 20.0, seed + 1, look, 1.0, 1.0)
			apart = maxf(apart, absf(a.breath - b.breath))
		assert_gt(apart, 0.5, "places %d and %d" % [seed, seed + 1])


func test_no_acts_during_a_battle() -> void:
	var p: UnitLife.Pose = UnitLife.Pose.new()
	for k: int in 600:
		UnitLife.stand(p, k / 30.0, 3, look, 1.0, 0.0)
		if p.act != 0.0 or p.head.x != 0.0:
			fail_test("acts at %.2f" % (k / 30.0))
			return
	pass_test("stands ready")


func test_stage_moves_units_and_reduce_motion_stops_them() -> void:
	var s: WarStage3D = _stage(_full_run())
	await wait_seconds(0.3)
	assert_ne(s._figs[0].shown_body, Color(0, 0, 0, 0))
	Save.data["reduce_motion"] = true
	await wait_process_frames(2)
	for f: WarStage3D.Fig in s._figs:
		assert_eq(f.shown_body, Color(0, 0, 0, 0))
		assert_eq(f.shown_head, Color(0, 0, 0, 0))


func test_a_picked_unit_answers() -> void:
	var s: WarStage3D = _stage(_full_run())
	await wait_process_frames(2)
	s._activate(2)
	await wait_process_frames(2)
	assert_gt(s._figs[2].greet, 0.0)
	assert_eq(s._figs[1].greet, 0.0)


func test_a_hit_pushes_away_from_the_attacker_and_a_heal_is_cast() -> void:
	var run: WarRun = _full_run()
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	var b: Battle = Battle.new(war, run.field(), run.field(), [] as Array[BannerDef])
	s.start_battle(b)
	var mine: Battle.Fighter
	var foe: Battle.Fighter
	for f: Battle.Fighter in b.fighters:
		if f.def.role == UnitDef.Role.TANK:
			if f.side == 0:
				mine = f
			else:
				foe = f
	s.add_events([{"from": mine, "to": foe, "amount": 5.0, "heal": false}] as Array[Dictionary])
	assert_eq(s._fig_of(foe).recoil, 0.0, "not before the shield is there")
	assert_true(await wait_until(func() -> bool: return s._fig_of(foe).recoil > 0.0, 1.0))
	assert_lt(s._fig_of(foe).recoil_dir.z, 0.0, "your units strike up the board")
	assert_eq(s._fig_of(mine).recoil, 0.0)
	s._fig_of(mine).swing.stop()
	s.add_events([{"from": mine, "to": mine, "amount": 5.0, "heal": true}] as Array[Dictionary])
	assert_true(s._fig_of(mine).swing.active())
	assert_eq(s._fig_of(mine).recoil, 0.0, "a heal does not hurt")
