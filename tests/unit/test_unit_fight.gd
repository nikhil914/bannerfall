extends GutTest
## Every weapon winds up before its blow, lands when it reaches the target, and never changes
## the battle.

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


func _run() -> WarRun:
	var run: WarRun = WarRun.new(war, 4242)
	for i: int in run.slots.size():
		run.slots[i] = Piece.new(war.units[i % war.units.size()], 1)
	return run


func _stage(run: WarRun) -> WarStage3D:
	var s: WarStage3D = WarStage3D.new()
	s.run = run
	s.size = Vector2(1008, 1180)
	add_child_autofree(s)
	return s


func _of(b: Battle, side: int, role: int) -> Battle.Fighter:
	for f: Battle.Fighter in b.fighters:
		if f.side == side and f.def.role == role:
			return f
	return null


func test_every_role_has_a_swing_shorter_than_its_cooldown() -> void:
	for u: UnitDef in war.units:
		assert_true(UnitFight.MOVES.has(u.role), u.id)
		assert_almost_eq(UnitFight.reach(u.role, UnitFight.beat(u.role, "strike")), 1.0, 0.001)
		assert_eq(UnitFight.reach(u.role, -1.0), 0.0)
		assert_almost_eq(UnitFight.reach(u.role, UnitFight.length(u.role)), 0.0, 0.001)
		# One second of battle takes 1 / 1.5 seconds at the slow speed.
		assert_lt(UnitFight.length(u.role), u.cooldown / 1.5, u.id)
		assert_lt(UnitFight.lands_after(u.role), 0.4, u.id)


func test_swings_end_at_rest() -> void:
	var p: UnitLife.Pose = UnitLife.Pose.new()
	for role: int in UnitFight.MOVES:
		var s: UnitFight.Swing = UnitFight.Swing.new()
		s.way = Vector3(1, 0, -2)
		s.dir = s.way.normalized()
		s.after = 0.0
		for k: int in 60:
			UnitFight.advance(s, role, 1.0 / 60.0)
			p.clear()
			UnitFight.apply(s, role, p, look)
			if role != UnitDef.Role.ASSASSIN:
				assert_lt(s.pos.length(), s.way.length() * 0.6, "stops short of the target")
		assert_false(s.active(), "role %d" % role)
		assert_eq(s.pos, Vector3.ZERO)
		assert_eq(s.solid, 1.0)


func test_front_rows_are_as_far_apart_as_the_moves_expect() -> void:
	var s: WarStage3D = _stage(_run())
	await wait_process_frames(2)
	var gap: float = s._figs[0].home.distance_to(s._figs[WarStage3D.ENEMY_BASE].home)
	assert_almost_eq(gap, UnitFight.NEXT_ROW, 0.1)
	assert_almost_eq(UnitFight.step_in(Vector3(0, 0, -UnitFight.NEXT_ROW), 0.3), 0.3, 0.001)
	assert_gt(UnitFight.step_in(Vector3(0, 0, -3.0), 0.3), 1.0, "runs up to a target further off")


func test_wind_up_starts_before_the_blow() -> void:
	var run: WarRun = _run()
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	var b: Battle = Battle.new(war, run.field(), run.field(), [] as Array[BannerDef])
	s.start_battle(b)
	var tank: Battle.Fighter = _of(b, 0, UnitDef.Role.TANK)
	while tank.timer > 0.15:
		b.step()
		s.add_events(b.events)
	assert_gt(s._fig_of(tank).swing.wind_to, 0.5)
	assert_lt(s._fig_of(tank).swing.after, 0.0)


func test_a_shot_unit_falls_when_the_arrow_lands() -> void:
	var run: WarRun = _run()
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	var b: Battle = Battle.new(war, run.field(), run.field(), [] as Array[BannerDef])
	s.start_battle(b)
	var archer: Battle.Fighter = _of(b, 0, UnitDef.Role.RANGED)
	var foe: Battle.Fighter = _of(b, 1, UnitDef.Role.PIERCE)
	foe.alive = false
	s.add_events([{"from": archer, "to": foe, "amount": 9.0, "heal": false}] as Array[Dictionary])
	var f: WarStage3D.Fig = s._fig_of(foe)
	assert_true(f.pending, "still stands while the arrow flies")
	assert_eq(f.fall, 0.0)
	assert_true(await wait_until(func() -> bool: return f.fall > 0.0, 1.0))
	assert_false(f.pending)


func test_the_picture_of_a_battle_never_changes_it() -> void:
	var run: WarRun = _run()
	var plain: Battle = Battle.new(war, run.field(), run.enemy_for_round(5), [] as Array[BannerDef])
	plain.run_to_end()
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	var b: Battle = Battle.new(war, run.field(), run.enemy_for_round(5), [] as Array[BannerDef])
	s.start_battle(b)
	while b.result == Battle.Result.RUNNING:
		b.step()
		s.add_events(b.events)
	assert_eq(b.result, plain.result)
	assert_eq(b.time, plain.time)
	for i: int in b.fighters.size():
		assert_eq(b.fighters[i].hp, plain.fighters[i].hp)
	s.end_battle()
	assert_true(s._queue.is_empty(), "nothing lands after the battle is put away")


func test_reduce_motion_shows_hits_at_once_and_in_place() -> void:
	Save.data["reduce_motion"] = true
	var run: WarRun = _run()
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	var b: Battle = Battle.new(war, run.field(), run.field(), [] as Array[BannerDef])
	s.start_battle(b)
	var shade: Battle.Fighter = _of(b, 0, UnitDef.Role.ASSASSIN)
	var foe: Battle.Fighter = _of(b, 1, UnitDef.Role.SPLASH)
	s.add_events([{"from": shade, "to": foe, "amount": 9.0, "heal": false}] as Array[Dictionary])
	assert_gt(s._fig_of(foe).flash, 0.0)
	assert_true(s._queue.is_empty())
	assert_false(s._fig_of(shade).swing.active())
	assert_eq(s._fx.live_sparks(), 0)


## The bow turns in the hand, so it has a mask of its own that covers the bow and not the archer.
func test_bow_mask_fits_the_archer() -> void:
	var img: Image = (load("res://assets/units/archer_weapon.png") as Texture2D).get_image()
	assert_eq(img.get_size(), Vector2i(UnitPicture.SIZE, UnitPicture.SIZE))
	assert_gt(img.get_pixel(116, 205).r, 0.9, "bow")
	assert_lt(img.get_pixel(120, 308).r, 0.1, "hand")
	assert_lt(img.get_pixel(260, 200).r, 0.1, "face")
