extends GutTest
## The 3D field must line up with the flat one: same places on screen, taps that round-trip,
## figures that stay inside their own place, and a scene within the node and material budget.

var war: WarDef = load("res://data/war.tres")


func _busy_run() -> WarRun:
	var run: WarRun = WarRun.new(war, 4242)
	for i: int in run.slots.size():
		run.slots[i] = Piece.new(war.units[i % war.units.size()], 1 + i % 3)
	return run


func _stage(run: WarRun, kind: String = "3d") -> WarStage:
	var s: WarStage = WarStage3D.new() if kind == "3d" else WarStage2D.new()
	s.run = run
	s.size = Vector2(1008, 1180)
	add_child_autofree(s)
	return s


func test_places_project_onto_the_flat_rects() -> void:
	var s: WarStage3D = _stage(_busy_run()) as WarStage3D
	await wait_process_frames(3)
	var cam: Camera3D = s.camera()
	var vp_scale: Vector2 = s.size / Vector2(s.viewport().size)
	for side: int in [0, 1]:
		var count: int = s.run.slots.size() if side == 0 else s.run.field_size()
		for i: int in count:
			var r: Rect2 = s.cell_rect(side, i)
			var w: Vector3 = s.to_world(r.get_center())
			assert_almost_eq(s.to_screen(w), r.get_center(), Vector2(0.01, 0.01))
			var p: Vector2 = cam.unproject_position(w) * vp_scale
			assert_almost_eq(p, r.get_center(), Vector2(1.5, 1.5), "place %d:%d" % [side, i])


func test_taps_round_trip() -> void:
	var s: WarStage3D = _stage(_busy_run()) as WarStage3D
	await wait_process_frames(2)
	for i: int in s.run.slots.size():
		var w: Vector3 = s.to_world(s.slot_rect(i).get_center())
		assert_eq(s._slot_at(s.to_screen(w)), i)
	for i: int in s.run.field_size():
		var w: Vector3 = s.to_world(s.enemy_rect(i).get_center())
		assert_eq(s._enemy_at(s.to_screen(w)), i)


func test_places_do_not_overlap_and_stay_inside() -> void:
	var s: WarStage = _stage(_busy_run())
	await wait_process_frames(1)
	var rects: Array[Rect2] = []
	for i: int in s.run.slots.size():
		rects.append(s.slot_rect(i))
	for i: int in s.run.field_size():
		rects.append(s.enemy_rect(i))
	var area: Rect2 = Rect2(Vector2.ZERO, s.size)
	for a: int in rects.size():
		assert_true(area.encloses(rects[a]))
		for b: int in range(a + 1, rects.size()):
			assert_false(rects[a].grow(-1).intersects(rects[b].grow(-1)), "%d overlaps %d" % [a, b])


func test_figures_stay_inside_their_own_place() -> void:
	var s: WarStage3D = _stage(_busy_run()) as WarStage3D
	await wait_process_frames(2)
	for i: int in s.run.slots.size():
		var r: Rect2 = s.slot_rect(i)
		var home: Vector3 = s._place_center(0, i)
		var top: Vector2 = s.to_screen(home + Vector3(0, UnitFigure.height(3), 0))
		var foot: Vector2 = s.to_screen(home)
		assert_true(r.has_point(top), "top of figure %d" % i)
		assert_true(r.has_point(foot), "foot of figure %d" % i)


func test_busiest_battle_stays_in_budget() -> void:
	var run: WarRun = _busy_run()
	var s: WarStage3D = _stage(run) as WarStage3D
	await wait_process_frames(2)
	var enemy: Array = []
	enemy.resize(run.field_size())
	for i: int in enemy.size():
		enemy[i] = Piece.new(war.units[(i + 2) % war.units.size()], 3)
	var b: Battle = Battle.new(war, run.field(), enemy, [] as Array[BannerDef])
	s.start_battle(b)
	for k: int in 40:
		b.step()
		s.add_events(b.events)
		await wait_process_frames(1)
	assert_lte(s.mesh_node_count(), 70)
	assert_lte(s.material_count(), 8)


func test_figure_meshes_stay_small() -> void:
	var style: Dictionary = Looks.style({})
	for u: UnitDef in war.units:
		for star: int in [1, 2, 3]:
			var m: ArrayMesh = UnitFigure.mesh(u, star, false, style)
			var tris: int = 0
			for sfc: int in m.get_surface_count():
				tris += (m.surface_get_arrays(sfc)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				assert_false((m.surface_get_arrays(sfc)[Mesh.ARRAY_NORMAL] as PackedVector3Array).is_empty())
			assert_lt(tris, 2500, "%s star %d" % [u.id, star])


func test_mesh_kit_shapes() -> void:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rounded_box(b, Transform3D.IDENTITY, Vector3(1, 0.5, 1), 0.1, Color.WHITE)
	var box_verts: int = b.vertex_count()
	assert_gt(box_verts, 24)
	assert_lt(box_verts, 400)
	MeshKit.chamfer_cylinder(b, Transform3D.IDENTITY, 0.5, 0.2, 0.05, Color.WHITE)
	MeshKit.pill(b, Transform3D.IDENTITY, 0.2, 0.6, Color.WHITE)
	var m: ArrayMesh = b.commit()
	var arrays: Array = m.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	assert_eq(verts.size(), normals.size())
	for n: Vector3 in normals:
		assert_almost_eq(n.length(), 1.0, 0.01)
	var aabb: AABB = m.get_aabb()
	assert_almost_eq(aabb.size.x, 1.0, 0.01)
	assert_almost_eq(aabb.size.y, 0.85, 0.02)


func test_looks_keep_team_colours_readable() -> void:
	for field: String in Looks.FIELDS:
		for base: String in Looks.BASES:
			var st: Dictionary = Looks.style({"field": field, "base": base})
			for team: Color in [st["ally"], st["enemy"]]:
				assert_gt(Ui.contrast(team, st["rim"]), 3.0, "%s rim" % field)
			assert_gt(Ui.contrast(st["rim"], st["grass"]), 3.0, "%s grass" % field)
			assert_gt(Ui.contrast(st["rim"], st["grass_enemy"]), 3.0, "%s enemy grass" % field)


## Godot's front faces run clockwise. A shape wound the other way shows its far inside.
func test_shapes_face_outwards() -> void:
	var at: Transform3D = Transform3D.IDENTITY
	var c: Color = Color.WHITE
	var shapes: Dictionary = {
		"box": func(b: MeshKit.Builder) -> void: MeshKit.rounded_box(b, at, Vector3.ONE, 0.1, c),
		"cylinder": func(b: MeshKit.Builder) -> void: MeshKit.chamfer_cylinder(b, at, 0.5, 0.2, 0.05, c),
		"pill": func(b: MeshKit.Builder) -> void: MeshKit.pill(b, at, 0.2, 0.6, c),
		"sphere": func(b: MeshKit.Builder) -> void: MeshKit.sphere(b, at, 0.2, c),
		"cone": func(b: MeshKit.Builder) -> void: MeshKit.cone(b, at, 0.2, 0.3, c),
		"rod": func(b: MeshKit.Builder) -> void: MeshKit.rod(b, at, Vector3.ZERO, Vector3(0.3, 0.5, -0.4), 0.1, c),
		"disc": func(b: MeshKit.Builder) -> void: MeshKit.disc(b, at, 0.2, c, c),
		"ring": func(b: MeshKit.Builder) -> void: MeshKit.ring(b, at, 0.2, 0.3, c),
		"frame": func(b: MeshKit.Builder) -> void: MeshKit.frame(b, at, 0.2, 0.1, c),
	}
	for name: String in shapes:
		var b: MeshKit.Builder = MeshKit.Builder.new()
		(shapes[name] as Callable).call(b)
		var arrays: Array = b.commit().surface_get_arrays(0)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var inside_out: int = 0
		for t: int in range(0, ix.size(), 3):
			var face: Vector3 = (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			if face.length() > 0.000001 and face.dot(n[ix[t]] + n[ix[t + 1]] + n[ix[t + 2]]) < 0.0:
				inside_out += 1
		assert_eq(inside_out, 0, name)


func test_merge_scale_settles() -> void:
	assert_almost_eq(WarStage3D.merge_scale(0.0, 0.3), Vector3.ONE, Vector3.ONE * 0.001)
	assert_almost_eq(WarStage3D.merge_scale(1.0, 0.3), Vector3.ONE, Vector3.ONE * 0.001)
	var early: Vector3 = WarStage3D.merge_scale(0.15, 0.3)
	assert_gt(early.x, early.y, "squashes first")


func test_rally_glows_only_on_helped_units() -> void:
	var run: WarRun = _busy_run()
	var s: WarStage3D = _stage(run) as WarStage3D
	await wait_process_frames(2)
	s.rally(PackedInt32Array([UnitDef.Role.TANK]), Color.WHITE)
	for i: int in run.slots.size():
		var tank: bool = (run.slots[i] as Piece).def.role == UnitDef.Role.TANK
		assert_eq(s._figs[i].glow > 0.0, tank, "slot %d" % i)


func test_visuals_cover_every_level() -> void:
	var v: VisualDef = Quality.visuals()
	for list: Array in [v.shadows, v.msaa, v.render_scale, v.particles, v.idle, v.rim]:
		assert_eq(list.size(), 3)
	for list: Array[float] in [v.render_scale, v.particles, v.idle, v.rim]:
		assert_true(list[0] >= list[1] and list[1] >= list[2])
