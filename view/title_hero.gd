class_name TitleHero
extends SubViewportContainer
## Home screen hero: a small 3D hill with a banner waving on it. Renders only while shown.

var _vp: SubViewport


func _init() -> void:
	custom_minimum_size = Vector2(340, 340)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true


func _ready() -> void:
	var p: Dictionary = Quality.params(Quality.effective())
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X if bool(p["msaa"]) else Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var world: Node3D = Node3D.new()
	_vp.add_child(world)
	var style: Dictionary = Looks.style(Collection.equipped(Progress.stats(Save.data), Save.get_value("looks_on", {}) as Dictionary))
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9a96b8")
	env.ambient_light_energy = 0.5
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(0.5, -0.78, -0.38).normalized(), Vector3.UP)
	sun.light_color = Color("#fff1dc")
	world.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.7
	cam.rotation_degrees = Vector3(-22, 0, 0)
	cam.position = Vector3(0, 0.55, 0) + cam.basis.z * 10.0
	world.add_child(cam)
	var clay: StandardMaterial3D = StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo = true
	clay.roughness = 0.7
	clay.rim_enabled = true
	clay.rim = 0.3
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var grass: Color = style["grass"]
	var hill: Transform3D = Transform3D(Basis().scaled(Vector3(1.0, 0.42, 0.8)), Vector3(0, -0.25, 0))
	MeshKit.sphere(b, hill, 0.75, grass, 20, 10)
	MeshKit.chamfer_cylinder(b, Transform3D(Basis(), Vector3(0, -0.32, 0)), 0.78, 0.1, 0.04, style["side"], 24)
	for k: int in 6:
		var a: float = TAU * k / 6.0 + 0.4
		MeshKit.sphere(b, Transform3D(Basis().scaled(Vector3(1, 0.6, 1)), Vector3(cos(a) * 0.55, -0.05, sin(a) * 0.4)), 0.05, style["speck"], 6, 3)
	var hill_node: MeshInstance3D = MeshInstance3D.new()
	hill_node.mesh = b.commit()
	hill_node.material_override = clay
	world.add_child(hill_node)
	var bb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rod(bb, Transform3D.IDENTITY, Vector3.ZERO, Vector3(0, 1.05, 0), 0.025, UnitFigure.WOOD, 8)
	MeshKit.sphere(bb, Transform3D(Basis(), Vector3(0, 1.07, 0)), 0.045, UnitFigure.STUD, 8, 4)
	var cols: int = 10
	var rows: int = 7
	var base: int = -1
	for j: int in rows + 1:
		for i: int in cols + 1:
			var u: float = float(i) / cols
			var v: float = float(j) / rows
			var tail: float = absf(v - 0.5) * 0.18 if i == cols else 0.0
			var idx: int = bb.add(Vector3(0.02 + u * 0.55 - tail, 1.02 - v * 0.42, 0), Vector3.BACK, Ui.ENEMY if not (absf(v - 0.5) < 0.12 and u > 0.15 and u < 0.7) else UnitFigure.STUD, Vector2(u, v))
			if base < 0:
				base = idx
	for j: int in rows:
		for i: int in cols:
			var q: int = base + j * (cols + 1) + i
			bb.quad(q, q + 1, q + cols + 2, q + cols + 1)
	var flag: MeshInstance3D = MeshInstance3D.new()
	flag.mesh = bb.commit()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WarStage3D._banner_shader()
	mat.set_shader_parameter("amp", 0.06 if bool(p["idle"]) and not Ui.reduce_motion() else 0.0)
	flag.material_override = mat
	flag.position = Vector3(-0.12, -0.02, 0.05)
	world.add_child(flag)
