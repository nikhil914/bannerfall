extends GutTest
## Every unit has a picture that stands on the shared anchor, and pictures move like figures did.

var war: WarDef = load("res://data/war.tres")


func test_every_unit_has_a_picture_on_the_anchor() -> void:
	for u: UnitDef in war.units:
		var tex: Texture2D = UnitPicture.texture(u)
		assert_not_null(tex, u.id)
		if tex == null:
			continue
		var img: Image = tex.get_image()
		assert_eq(img.get_size(), Vector2i(UnitPicture.SIZE, UnitPicture.SIZE), u.id)
		assert_true(img.has_mipmaps(), "%s needs mipmaps" % u.id)
		img.clear_mipmaps()
		var used: Rect2i = img.get_used_rect()
		assert_almost_eq(float(used.position.y), UnitPicture.TOP * UnitPicture.SIZE, 6.0, "%s top" % u.id)
		assert_almost_eq(float(used.end.y), UnitPicture.FEET * UnitPicture.SIZE + 8.0, 6.0, "%s feet" % u.id)
		assert_gt(used.position.x, 15, "%s left edge" % u.id)
		assert_lt(used.end.x, UnitPicture.SIZE - 15, "%s right edge" % u.id)


## A leftover of the key colour would show as a pink edge on the board.
func test_pictures_have_no_magenta_left() -> void:
	for u: UnitDef in war.units:
		var img: Image = UnitPicture.texture(u).get_image()
		var pink: int = 0
		for y: int in range(0, UnitPicture.SIZE, 2):
			for x: int in range(0, UnitPicture.SIZE, 2):
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.2 and minf(c.r, c.b) - c.g > 0.35:
					pink += 1
		assert_eq(pink, 0, u.id)


func test_bust_keeps_the_shape_of_its_rect() -> void:
	for s: Vector2 in [Vector2(226, 140), Vector2(100, 100), Vector2(400, 90), Vector2(90, 200)]:
		var r: Rect2 = UnitPicture.bust_region(s)
		assert_almost_eq(r.size.x / r.size.y, s.x / s.y, 0.01)
		assert_true(Rect2(0, 0, UnitPicture.SIZE, UnitPicture.SIZE).encloses(r), str(s))


func test_strike_leans_back_first() -> void:
	var s: UnitFight.Swing = UnitFight.Swing.new()
	var p: UnitLife.Pose = UnitLife.Pose.new()
	s.dir = Vector3.FORWARD
	s.wind = 1.0
	UnitFight.apply(s, UnitDef.Role.PIERCE, p, Quality.visuals())
	assert_gt(s.pos.z, 0.0, "leans away from the target")
	assert_lt(p.act, 0.0, "pulls the spear back")
	s.wind = 0.0
	s.after = UnitFight.beat(UnitDef.Role.PIERCE, "strike")
	p.clear()
	UnitFight.apply(s, UnitDef.Role.PIERCE, p, Quality.visuals())
	assert_lt(s.pos.z, -0.2, "strikes at the target")
	assert_gt(p.act, 1.0)


func _stage(run: WarRun) -> WarStage3D:
	var s: WarStage3D = WarStage3D.new()
	s.run = run
	s.size = Vector2(1008, 1180)
	add_child_autofree(s)
	return s


## The feet land on the plinth, and the picture never hides the stars of the row behind.
func test_pictures_stand_on_their_plinth() -> void:
	var run: WarRun = WarRun.new(war, 4242)
	for i: int in run.slots.size():
		run.slots[i] = Piece.new(war.units[i % war.units.size()], 3)
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	var cell: float = s.cell()
	for i: int in run.field_size():
		var f: WarStage3D.Fig = s._figs[i]
		assert_true(f.picture)
		var feet: Vector2 = s.to_screen(f.node.position)
		assert_true(s.slot_rect(i).has_point(feet), "feet %d" % i)
		if i >= war.cols:
			var top: float = s.to_screen(f.home + Vector3(0, f.height, 0)).y
			var behind: WarStage3D.Fig = s._figs[i - war.cols]
			var studs: float = s.to_screen(behind.home + Vector3(0, 0.08, 0.27)).y + 0.046 * cell
			assert_gt(top, studs, "stars behind %d" % i)


func test_tapped_move_hops_and_swaps() -> void:
	var saved: Variant = Save.get_value("reduce_motion", null)
	Save.data["reduce_motion"] = false
	var run: WarRun = WarRun.new(war, 4242)
	run.slots[0] = Piece.new(war.units[0], 1)
	run.slots[1] = Piece.new(war.units[1], 1)
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	s.move_requested.connect(func(_a: int, b: int) -> void: s.land(b))
	s._activate(0)
	s._activate(1)
	assert_gt(s._figs[0].hop, 0.0)
	assert_gt(s._figs[1].hop, 0.0)
	assert_eq(s._figs[1].hop_from, s._figs[0].home)
	assert_eq(s._moved_from, -1)
	if saved == null:
		Save.data.erase("reduce_motion")
	else:
		Save.data["reduce_motion"] = saved


func test_merged_units_slide_into_the_one_that_stays() -> void:
	var saved: Variant = Save.get_value("reduce_motion", null)
	Save.data["reduce_motion"] = false
	var run: WarRun = WarRun.new(war, 4242)
	for i: int in [0, 1]:
		run.slots[i] = Piece.new(war.units[0], 1)
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	run.slots[0] = Piece.new(war.units[0], 2)
	run.slots[1] = null
	s.merge_into(0, [1] as Array[int])
	s.refresh_access()
	await wait_process_frames(1)
	var f: WarStage3D.Fig = s._figs[1]
	assert_true(f.node.visible, "still sliding")
	assert_true(s.is_busy())
	await wait_seconds(0.4)
	assert_false(f.node.visible, "gone after the slide")
	if saved == null:
		Save.data.erase("reduce_motion")
	else:
		Save.data["reduce_motion"] = saved


func test_a_drawn_picture_stays_loaded() -> void:
	for def: UnitDef in war.units:
		var held: WeakRef = weakref(UnitPicture.texture(def))
		await wait_process_frames(1)
		assert_not_null(held.get_ref(), "a card draws white once it is freed: %s" % def.id)


## The Compatibility renderer can address only 16 instances with instance uniforms. A fuller
## board reads past them, which phones draw as torn and missing units.
func test_no_shader_uses_instance_uniforms() -> void:
	for file: String in ResourceLoader.list_directory("res://view/shaders"):
		if file.ends_with(".gdshader"):
			var code: String = (load("res://view/shaders/" + file) as Shader).code
			assert_false(code.contains("instance uniform"), file)


func test_units_of_one_kind_fade_on_their_own() -> void:
	var run: WarRun = WarRun.new(war, 4242)
	run.slots[0] = Piece.new(war.units[0], 1)
	run.slots[1] = Piece.new(war.units[0], 1)
	var s: WarStage3D = _stage(run)
	await wait_process_frames(2)
	s._set_solid(s._figs[0], 0.2)
	assert_almost_eq(float(s._figs[0].mat.get_shader_parameter("solid")), 0.2, 0.001)
	assert_ne(s._figs[1].mat.get_shader_parameter("solid"), 0.2)
	# A new unit in the same place starts solid.
	run.slots[0] = Piece.new(war.units[1], 1)
	s._sync()
	assert_eq(s._figs[0].solid, 1.0)
	assert_ne(s._figs[0].mat.get_shader_parameter("solid"), 0.2)
