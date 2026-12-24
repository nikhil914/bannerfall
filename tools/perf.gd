extends Node
## Prints draw calls and triangles of the 3D field in three states: a small board,
## the biggest board and the busiest effect moment. Run with tools/perf.sh (needs a GPU
## driver or xvfb with OpenGL 3). Frame times under a software driver mean nothing; counts do.

const STATES: Array[String] = ["small", "biggest", "busiest"]


func _ready() -> void:
	await get_tree().process_frame
	var war: WarDef = load("res://data/war.tres")
	var root: Window = get_tree().root
	for state: String in STATES:
		var run: WarRun = WarRun.new(war, 2024)
		var host: Control = Control.new()
		host.size = Vector2(root.get_visible_rect().size)
		root.add_child(host)
		var stage: WarStage3D = WarStage3D.new()
		stage.run = run
		stage.quality = Quality.Level.HIGH
		stage.size = Vector2(1008, 1180)
		host.add_child(stage)
		match state:
			"small":
				run.slots[0] = Piece.new(war.units[0], 1)
				run.slots[1] = Piece.new(war.units[1], 1)
			_:
				for i: int in run.slots.size():
					run.slots[i] = Piece.new(war.units[i % war.units.size()], 1 + i % 3)
		stage.refresh_access()
		for k: int in 5:
			await get_tree().process_frame
		var draws: int = 0
		var tris: int = 0
		if state == "busiest":
			var enemy: Array = []
			enemy.resize(run.field_size())
			for i: int in enemy.size():
				enemy[i] = Piece.new(war.units[(i + 1) % war.units.size()], 2)
			var b: Battle = Battle.new(war, run.field(), enemy, [] as Array[BannerDef])
			stage.start_battle(b)
			for k: int in 30:
				b.step()
				stage.add_events(b.events)
				await get_tree().process_frame
				draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				tris = maxi(tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			stage.celebrate()
			for k: int in 3:
				await get_tree().process_frame
		for k: int in 10:
			await get_tree().process_frame
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			tris = maxi(tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		print("perf %s: draw calls %d, triangles %d, mesh nodes %d, materials %d" % [state, draws, tris, stage.mesh_node_count(), stage.material_count()])
		host.queue_free()
		await get_tree().process_frame
	get_tree().quit()
