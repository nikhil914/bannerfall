extends GutTest
## Hit stop and shake live on their own clock and switch off with Reduce motion.


func test_hit_stop_freezes_effect_time_only() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.hit_stop(0.06)
	assert_true(c.is_stopped())
	assert_almost_eq(c.advance(0.05), 0.0, 0.0001)
	assert_almost_eq(c.advance(0.05), 0.04, 0.0001)
	assert_almost_eq(c.real_time, 0.1, 0.0001)
	assert_almost_eq(c.advance(0.016), 0.016, 0.0001)


func test_hit_stop_is_capped() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.hit_stop(1.0)
	assert_almost_eq(c.advance(0.2), 0.2 - 0.09, 0.0001)


func test_trauma_shake_and_decay() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.add_trauma(0.4)
	c.add_trauma(0.4)
	assert_almost_eq(c.trauma, 0.8, 0.0001)
	c.advance(0.1)
	var s: Vector3 = c.shake()
	assert_lte(absf(s.x), EffectsClock.MAX_OFFSET)
	assert_lte(absf(s.z), EffectsClock.MAX_ROLL_DEG)
	for k: int in 120:
		c.advance(0.016)
	assert_eq(c.trauma, 0.0)
	assert_eq(c.shake(), Vector3.ZERO)


func test_reduce_motion_turns_off_hit_stop_and_shake() -> void:
	var c: EffectsClock = EffectsClock.new()
	c.calm = true
	c.hit_stop(0.08)
	c.add_trauma(1.0)
	assert_false(c.is_stopped())
	assert_almost_eq(c.advance(0.05), 0.05, 0.0001)
	assert_eq(c.shake(), Vector3.ZERO)


func test_shake_setting_off_and_low() -> void:
	var off: EffectsClock = EffectsClock.new()
	off.shake_level = 0
	off.add_trauma(1.0)
	assert_eq(off.shake(), Vector3.ZERO)
	var low: EffectsClock = EffectsClock.new()
	var full: EffectsClock = EffectsClock.new()
	low.shake_level = 1
	for c: EffectsClock in [low, full]:
		c.add_trauma(1.0)
		c.advance(0.013)
	assert_almost_eq(low.shake().x * 2.0, full.shake().x, 0.0001)


func test_haptic_pulses_are_short() -> void:
	for key: String in Sfx.HAPTICS:
		var h: Array = Sfx.HAPTICS[key]
		assert_lte(int(h[0]), 30, key)
		assert_between(float(h[1]), 0.0, 1.0, key)


func test_chain_pitch_rises_a_semitone_and_caps_at_an_octave() -> void:
	assert_almost_eq(Sfx.chain_pitch(0), 1.0, 0.0001)
	assert_almost_eq(Sfx.chain_pitch(1), pow(2.0, 1.0 / 12.0), 0.0001)
	assert_almost_eq(Sfx.chain_pitch(30), 2.0, 0.0001)


func test_reduce_motion_stage_has_no_idle_or_shake() -> void:
	var saved: Variant = Save.get_value("reduce_motion", null)
	Save.data["reduce_motion"] = true
	var run: WarRun = WarRun.new(load("res://data/war.tres"), 5)
	var s: WarStage3D = WarStage3D.new()
	s.run = run
	s.size = Vector2(1008, 1180)
	add_child_autofree(s)
	await wait_process_frames(3)
	s.effects_clock().add_trauma(1.0)
	s.effects_clock().hit_stop(0.08)
	assert_false(s.effects_clock().is_stopped())
	assert_eq(s.effects_clock().shake(), Vector3.ZERO)
	if saved == null:
		Save.data.erase("reduce_motion")
	else:
		Save.data["reduce_motion"] = saved
