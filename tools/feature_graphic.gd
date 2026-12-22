extends Node
## Draws the 1024x500 Google Play feature graphic from the game's own figures (see tools/feature_graphic.sh).

const SIZE: Vector2i = Vector2i(1024, 500)
## x, z, unit id, star
const ALLIES: Array = [[-1.0, 0.45, "shieldbearer", 2], [-1.75, 0.6, "pikeman", 1], [-1.45, -0.35, "archer", 1], [-2.35, 0.1, "mender", 1], [-2.3, -0.65, "ember_mage", 2]]
const ENEMIES: Array = [[1.0, 0.45, "shade", 2], [1.75, 0.6, "shieldbearer", 1], [1.45, -0.35, "pikeman", 1], [2.35, 0.1, "archer", 1], [2.3, -0.65, "ember_mage", 1]]

var _world: Node3D
var _clay: StandardMaterial3D
var _glow: StandardMaterial3D
var _style: Dictionary = Looks.style({"banner": "tower"})


func _ready() -> void:
	var vp: SubViewport = SubViewport.new()
	vp.size = SIZE * 2
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_world = Node3D.new()
	vp.add_child(_world)
	_light()
	_ground()
	for side: Array in [[ALLIES, false], [ENEMIES, true]]:
		for f: Array in side[0]:
			_figure(f, side[1])
	_banner(Vector3(-3.0, 0, -0.3), false)
	_banner(Vector3(3.0, 0, -0.3), true)
	var title: Control = Control.new()
	title.size = Vector2(SIZE * 2)
	title.theme = Ui.theme(Ui.ENEMY)
	vp.add_child(title)
	_text(title, "Bannerfall", 210, 24.0, Ui.TEXT)
	_text(title, "Draft. Merge three. Hold the line.", 66, 270.0, Ui.GOLD)
	for i: int in 20:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()


func _text(on: Control, text: String, px: int, y: float, colour: Color) -> void:
	var l: Label = Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(SIZE.x * 2, px * 1.2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", UnitFigure.INK)
	l.add_theme_constant_override("outline_size", int(px * 0.16))
	on.add_child(l)


func _light() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2b2f4a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9a5c4")
	env.ambient_light_energy = 0.55
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(0.5, -0.78, -0.38).normalized(), Vector3.UP)
	sun.light_color = Color("#fff1dc")
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.65
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	_world.add_child(sun)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 6.6
	cam.rotation_degrees = Vector3(-28, 0, 0)
	cam.position = Vector3(0, 0.95, 0) + cam.basis.z * 15.0
	_world.add_child(cam)
	_clay = StandardMaterial3D.new()
	_clay.vertex_color_use_as_albedo = true
	_clay.roughness = 0.7
	_clay.metallic_specular = 0.4
	_clay.rim_enabled = true
	_clay.rim = 0.3
	_clay.rim_tint = 0.5
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.emission_enabled = true
	_glow.emission = Color("#ff9a3a")


func _ground() -> void:
	_slab(Vector3(0, -0.34, 0.7), Vector3(9.0, 0.6, 3.6), (_style["grass"] as Color).darkened(0.2))
	_slab(Vector3(0, -0.33, 0.7), Vector3(0.45, 0.6, 3.6), (_style["dirt"] as Color).darkened(0.2))
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 70:
		var x: float = rng.randf_range(-3.6, 3.6)
		if absf(x) > 0.35:
			MeshKit.sphere(b, Transform3D(Basis().scaled(Vector3(1, 0.6, 1)), Vector3(x, -0.03, rng.randf_range(-0.95, 1.4))), 0.035, _style["speck"], 6, 3)
	_add(b.commit(), Transform3D.IDENTITY)


func _slab(at: Vector3, size: Vector3, colour: Color) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.9
	box.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.position = at
	_world.add_child(node)


func _figure(f: Array, enemy: bool) -> void:
	var war: WarDef = load("res://data/war.tres")
	for u: UnitDef in war.units:
		if u.id == str(f[2]):
			# Meshes face up the field; turn both sides toward the middle and a little to the camera.
			var turn: float = -0.95 if enemy else -2.2
			var node: MeshInstance3D = _add(UnitFigure.mesh(u, int(f[3]), enemy, _style), Transform3D(Basis(Vector3.UP, turn), Vector3(float(f[0]), 0.0, float(f[1]))))
			node.set_surface_override_material(1, _glow)


func _banner(at: Vector3, enemy: bool) -> void:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var dir: float = 1.0 if not enemy else -1.0
	MeshKit.rod(b, Transform3D.IDENTITY, Vector3.ZERO, Vector3(0, 1.55, 0), 0.03, UnitFigure.WOOD, 8)
	MeshKit.sphere(b, Transform3D(Basis(), Vector3(0, 1.57, 0)), 0.055, UnitFigure.STUD, 8, 4)
	var cloth: Color = Ui.ENEMY if enemy else Ui.ALLY
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(dir * 0.3, 1.25, 0)), Vector3(0.56, 0.46, 0.03), 0.01, cloth)
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(dir * 0.3, 1.25, 0.012)), Vector3(0.3, 0.08, 0.03), 0.01, UnitFigure.STUD)
	_add(b.commit(), Transform3D(Basis(), at))


func _add(mesh: Mesh, at: Transform3D) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	node.set_surface_override_material(0, _clay)
	_world.add_child(node)
	return node
