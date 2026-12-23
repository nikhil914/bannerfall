extends Node
## Screenshot helper. Args after --: out.png level [x,y taps, waitN, key:NAME, seed:N, wipe ...];
## level -1 = title. seed:N starts round 1 of a campaign with that seed, wipe clears the save
## first. Taps are in 540x960 window coordinates at any resolution.

func _ready() -> void:
	var root: Window = get_tree().root
	var process_frame: Signal = get_tree().process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0]
	var level: int = int(args[1])
	var tap_scale: float = float(root.size.x) / 540.0
	for a: String in args:
		if a == "wipe":
			Save.data = {"version": Save.VERSION, "stars": {}, "sound": false, "haptics": true}
			Save.flush()
		elif a.begins_with("seed:"):
			Save.set_value("run", {"seed": int(a.substr(5)), "daily": "", "actions": []})
		elif a.begins_with("set:"):
			var kv: PackedStringArray = a.substr(4).split("=")
			Save.set_value(kv[0], JSON.parse_string(kv[1]))
		elif a.begins_with("safe:"):
			# safe:top:bottom, a cutout and a system bar in canvas px.
			var s: PackedStringArray = a.split(":")
			Ui.safe_override = Vector4(0, float(s[1]), 0, float(s[2]))
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(main)
	for i: int in 10:
		await process_frame
	if level >= 0:
		main.call("start_game", level)
	for i: int in 10:
		await process_frame
	for k: int in range(2, args.size()):
		var a: String = args[k]
		if a == "wipe" or a.begins_with("seed:") or a.begins_with("set:") or a.begins_with("safe:"):
			continue
		if a.begins_with("key:"):
			var kev: InputEventKey = InputEventKey.new()
			kev.keycode = OS.find_keycode_from_string(a.substr(4))
			kev.pressed = true
			root.push_input(kev)
			var kup: InputEventKey = kev.duplicate()
			kup.pressed = false
			root.push_input(kup)
			for i: int in 5:
				await process_frame
			continue
		if a.begins_with("wait"):
			for i: int in int(a.substr(4)):
				await process_frame
			continue
		var p: PackedStringArray = a.split(",")
		var pos: Vector2 = Vector2(float(p[0]), float(p[1])) * tap_scale
		var ev: InputEventMouseButton = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev)
		var up: InputEventMouseButton = ev.duplicate()
		up.pressed = false
		root.push_input(up)
		for i: int in 5:
			await process_frame
	for i: int in 5:
		await process_frame
	root.get_texture().get_image().save_png(out)
	get_tree().quit()
