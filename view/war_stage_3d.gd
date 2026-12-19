class_name WarStage3D
extends WarStage
## The field as a tabletop diorama: a grass plateau with a dirt line between the two sides,
## a wooden bench ledge in front, clay figures on team bases and cloth banners.
## The ground is laid out so every place projects onto the same screen rect as WarStage2D:
## an orthographic camera tilted by PITCH, world x in cells, world z in cells / sin(PITCH).
## Taps, drag and screen reader buttons therefore work exactly as on the flat field.

## Auto graphics stepped down; the level is saved already.
signal quality_lowered(level: int)
## Saver is still too slow: the view offers Simple board once.
signal simple_offered

const PITCH_DEG: float = 50.0
const FIG_FORWARD: float = 0.1
const DRAG_HEIGHT: float = 0.35
const ENEMY_BASE: int = 12
const MAX_NUMBERS: int = 8

var style: Dictionary = {}
var quality: int = Quality.Level.HIGH

var _container: SubViewportContainer
var _vp: SubViewport
var _world: Node3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _board: MeshInstance3D
var _figs: Array[Fig] = []
var _shadows: MultiMeshInstance3D
var _marks: MultiMeshInstance3D
var _banners: Array[Node3D] = []
var _banner_fall: Array[float] = []
var _overlay: Control
var _mats: Dictionary = {}
var _layout_key: String = ""
var _time: float = 0.0
var _hop: float = 0.0
var _focus: int = -1
var _focus_enemy: bool = false
var _lineup: Array = []
var _lineup_round: int = -1
var _clock: EffectsClock = EffectsClock.new()
var _fx: StageFx
var _numbers: Array[Dictionary] = []
var _felled: int = 0
var _cheer: float = 0.0
var _idle: bool = true
var _banner_amp: float = 0.05
## Banners shown standing. During a battle the run already counts its result, so this only
## drops when the view says a banner fell.
var _standing: int = -1
var _watch: QualityWatch


## Animation state of one figure.
class Fig:
	extends RefCounted
	var node: MeshInstance3D
	var key: String = ""
	var home: Vector3 = Vector3.ZERO
	var yaw: float = 0.0
	var shown: bool = false
	var drop: float = 0.0
	var pop: float = 0.0
	var back: float = 0.0
	var back_from: Vector3 = Vector3.ZERO
	var lunge: float = 0.0
	var dir: Vector3 = Vector3.ZERO
	var flash: float = 0.0
	var fall: float = 0.0
	var dead: bool = false
	var gather: float = 0.0
	var gather_to: Vector3 = Vector3.ZERO
	var height: float = 0.6
	var pop_delay: float = 0.0
	var dust: bool = false
	## An arrow is still flying at this figure; it falls when it lands.
	var pending: bool = false


func _ready() -> void:
	super._ready()
	if style.is_empty():
		style = Looks.style({})
	_build_scene()
	_watch = QualityWatch.new(quality, Quality.setting() == Quality.Level.AUTO, Save.get_value("simple_offer", "") != "")
	resized.connect(_relayout)
	_relayout.call_deferred()


static func sin_p() -> float:
	return sin(deg_to_rad(PITCH_DEG))


static func cos_p() -> float:
	return cos(deg_to_rad(PITCH_DEG))


## Stage point (local px) to the world point on the plane at height y.
func to_world(p: Vector2, y: float = 0.0) -> Vector3:
	var c: float = cell()
	var sx: float = (p.x - size.x * 0.5) / c
	var sy: float = (p.y - size.y * 0.5) / c
	return Vector3(sx, y, (sy + y * cos_p()) / sin_p())


## World point to stage point (local px). Matches the camera's projection.
func to_screen(w: Vector3) -> Vector2:
	var c: float = cell()
	return Vector2(w.x * c + size.x * 0.5, (w.z * sin_p() - w.y * cos_p()) * c + size.y * 0.5)


func camera() -> Camera3D:
	return _camera


func viewport() -> SubViewport:
	return _vp


## Mesh and multimesh nodes in the scene, for the budget test.
func mesh_node_count() -> int:
	var n: int = 0
	for node: Node in _world.find_children("*", "GeometryInstance3D", true, false):
		if node is MeshInstance3D or node is MultiMeshInstance3D:
			n += 1
	return n


func material_count() -> int:
	return _mats.size()


# Scene ------------------------------------------------------------------------------------

func _build_scene() -> void:
	var p: Dictionary = Quality.params(quality)
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_container)
	move_child(_container, 0)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.disable_3d = false
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vp.msaa_3d = Viewport.MSAA_2X if bool(p["msaa"]) else Viewport.MSAA_DISABLED
	# Compatibility honours scaling_3d_scale with bilinear scaling in 4.6, so the 3D pass
	# renders smaller and the 2D overlay stays sharp.
	_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_vp.scaling_3d_scale = float(p["scale"])
	_container.add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	move_child(_overlay, 1)
	_make_materials(p)
	_idle = bool(p["idle"])
	_clock.calm = Ui.reduce_motion()
	_clock.shake_level = clampi(int(Save.get_value("shake", 2)), 0, 2)
	for i: int in MAX_NUMBERS:
		_numbers.append({"t": 0.0})
	var we: WorldEnvironment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = style["sky"]
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = (style["sky"] as Color).lerp(Color("#c8c4e0"), 0.55)
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.glow_enabled = bool(p["glow"])
	_env.glow_intensity = 0.4
	_env.glow_hdr_threshold = 1.1
	_env.fog_enabled = bool(p["fog"])
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = style["sky"]
	_env.fog_depth_begin = 31.5
	_env.fog_depth_end = 40.0
	_env.fog_density = 0.3
	we.environment = _env
	_world.add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.basis = Basis.looking_at(Vector3(0.5, -0.78, -0.38).normalized(), Vector3.UP)
	_sun.light_color = Color("#fff1dc")
	_sun.light_energy = _sun_energy(bool(p["shadows"]))
	_sun.shadow_enabled = bool(p["shadows"])
	_sun.shadow_opacity = 0.65
	_sun.shadow_blur = 1.5
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 40.0
	_world.add_child(_sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.rotation_degrees = Vector3(-PITCH_DEG, 0, 0)
	_camera.near = 0.1
	_camera.far = 60.0
	_world.add_child(_camera)
	_board = MeshInstance3D.new()
	_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(p["shadows"]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_board)
	_shadows = _multi(MeshKit.blob_shadow_quad(), 24, _mats["shadow"])
	var fb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.frame(fb, Transform3D.IDENTITY, 0.46, 0.07, Color.WHITE)
	_marks = _multi(fb.commit(), 24, _mats["fx"])
	for i: int in ENEMY_BASE + run.field_size():
		var f: Fig = Fig.new()
		f.node = MeshInstance3D.new()
		f.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.node.visible = false
		_world.add_child(f.node)
		_figs.append(f)
	_fx = StageFx.new(_world, _mats["fx"])
	_fx.budget = float(p["particles"])
	for i: int in run.war.lives + 1:
		var bn: MeshInstance3D = MeshInstance3D.new()
		bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bn.material_override = _mats["banner"]
		_world.add_child(bn)
		_banners.append(bn)
		_banner_fall.append(0.0)


## The Compatibility renderer lights a shadowless sun more dimly, so it gets more energy to
## keep every graphics level looking the same.
static func _sun_energy(shadows: bool) -> float:
	return 1.2 if shadows else 1.8


## Applies a graphics level to the running scene.
func apply_quality(level: int) -> void:
	quality = level
	var p: Dictionary = Quality.params(level)
	_vp.msaa_3d = Viewport.MSAA_2X if bool(p["msaa"]) else Viewport.MSAA_DISABLED
	_vp.scaling_3d_scale = float(p["scale"])
	_sun.shadow_enabled = bool(p["shadows"])
	_sun.light_energy = _sun_energy(bool(p["shadows"]))
	_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(p["shadows"]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_env.fog_enabled = bool(p["fog"])
	_env.glow_enabled = bool(p["glow"])
	(_mats["glow"] as StandardMaterial3D).emission_energy_multiplier = 1.6 if bool(p["glow"]) else 0.9
	_fx.budget = float(p["particles"])
	_idle = bool(p["idle"])
	_banner_amp = 0.05 if _idle and not Ui.reduce_motion() else 0.0


func _make_materials(p: Dictionary) -> void:
	var clay: StandardMaterial3D = StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo = true
	clay.roughness = 0.7
	clay.metallic_specular = 0.4
	clay.rim_enabled = true
	clay.rim = 0.3
	clay.rim_tint = 0.5
	_mats["clay"] = clay
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.emission_enabled = true
	glow.emission = Color("#ff9a3a")
	glow.emission_energy_multiplier = 1.6 if bool(p["glow"]) else 0.9
	_mats["glow"] = glow
	var shadow: StandardMaterial3D = StandardMaterial3D.new()
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.vertex_color_use_as_albedo = true
	shadow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mats["shadow"] = shadow
	var fx: StandardMaterial3D = StandardMaterial3D.new()
	fx.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fx.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fx.vertex_color_use_as_albedo = true
	fx.cull_mode = BaseMaterial3D.CULL_DISABLED
	fx.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mats["fx"] = fx
	var flash: StandardMaterial3D = StandardMaterial3D.new()
	flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash.albedo_color = Color(1, 1, 1, 0.55)
	_mats["flash"] = flash
	var banner: ShaderMaterial = ShaderMaterial.new()
	banner.shader = _banner_shader()
	_banner_amp = 0.05 if bool(p["idle"]) and not Ui.reduce_motion() else 0.0
	banner.set_shader_parameter("amp", _banner_amp)
	_mats["banner"] = banner


static func _banner_shader() -> Shader:
	var s: Shader = Shader.new()
	s.code = """shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float amp = 0.05;
uniform float speed = 2.6;
void vertex() {
	float w = clamp(UV.x, 0.0, 1.0);
	float t = TIME * speed;
	VERTEX.z += sin(t + VERTEX.x * 10.0 + VERTEX.y * 4.0) * amp * w;
	VERTEX.y += sin(t * 0.7 + VERTEX.x * 6.0) * amp * 0.4 * w;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
}
"""
	return s


func _multi(mesh: Mesh, count: int, mat: Material) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(node)
	return node


# Layout -----------------------------------------------------------------------------------

func _relayout() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var c: float = cell()
	_camera.size = size.x / c
	_camera.position = Vector3(0, 0, 0) + _camera.basis.z * 30.0
	var key: String = "%d:%d:%s" % [int(size.x), int(size.y), str(style.get("key", ""))]
	if key != _layout_key:
		_layout_key = key
		_build_board()
		_build_banners()
	_sync()


func _place_center(side: int, index: int) -> Vector3:
	return to_world(cell_rect(side, index).get_center()) + Vector3(0, 0, FIG_FORWARD)


func _build_board() -> void:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var zs: float = 1.0 / sin_p()
	var w: WarDef = run.war
	var e_top: Vector3 = to_world(enemy_rect((w.rows - 1) * w.cols).position)
	var p_bot: Vector3 = to_world(slot_rect(run.field_size() - 1).end)
	var x0: float = e_top.x - 0.14
	var x1: float = p_bot.x + 0.14
	var z0: float = e_top.z - 0.14 * zs
	var z1: float = p_bot.z + 0.14 * zs
	var grass: Color = style["grass"]
	var side: Color = style["side"]
	# Table far below the plateau, wide enough to fill the view.
	var tw: float = size.x / cell() + 6.0
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(0, -0.55, (z0 + z1) * 0.5 + 3.0)), Vector3(tw, 0.2, (z1 - z0) + 30.0), 0.05, style["table"], 1)
	# Plateau: earth sides, grass top.
	var pc: Vector3 = Vector3((x0 + x1) * 0.5, -0.2, (z0 + z1) * 0.5)
	MeshKit.rounded_box(b, Transform3D(Basis(), pc), Vector3(x1 - x0, 0.36, z1 - z0), 0.07, side)
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(pc.x, -0.045, pc.z)), Vector3(x1 - x0 - 0.04, 0.06, z1 - z0 - 0.04), 0.03, grass.lightened(0.04))
	# Dirt line between the sides.
	var mid_y: float = (enemy_rect(0).end.y + slot_rect(0).position.y) * 0.5
	var mz: float = to_world(Vector2(0, mid_y)).z
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(pc.x, -0.012, mz)), Vector3(x1 - x0 - 0.2, 0.03, 0.14 * zs), 0.012, style["dirt"])
	for k: int in 7:
		var x: float = lerpf(x0 + 0.3, x1 - 0.3, float(k) / 6.0)
		MeshKit.sphere(b, Transform3D(Basis().scaled(Vector3(1.4, 0.5, 1.0)), Vector3(x, 0.0, mz + sin(k * 2.3) * 0.05)), 0.03, (style["dirt"] as Color).darkened(0.2), 6, 3)
	# Tiles.
	for i: int in run.field_size():
		_tile(b, enemy_rect(i), style["grass_enemy"], 0.0)
		_tile(b, slot_rect(i), grass, 0.0)
	# Bench ledge with slots.
	var b0: Vector3 = to_world(slot_rect(run.field_size()).position)
	var b1: Vector3 = to_world(slot_rect(run.slots.size() - 1).end)
	var bc: Vector3 = Vector3((b0.x + b1.x) * 0.5, -0.12, (b0.z + b1.z) * 0.5)
	var wood: Color = Color("#9a6a3e")
	MeshKit.rounded_box(b, Transform3D(Basis(), bc), Vector3(b1.x - b0.x + 0.2, 0.22, b1.z - b0.z + 0.2 * zs), 0.05, wood)
	for i: int in range(run.field_size(), run.slots.size()):
		_tile(b, slot_rect(i), wood.darkened(0.22), 0.0)
	# Tufts and pebbles round the plateau edge.
	var speck: Color = style["speck"]
	for k: int in 18:
		var t: float = float(k) / 18.0
		var along: bool = k % 2 == 0
		var x: float = lerpf(x0 + 0.05, x1 - 0.05, fmod(t * 7.31, 1.0)) if along else (x0 - 0.02 if k % 4 == 1 else x1 + 0.02)
		var z: float = (z0 + 0.02 if k % 3 == 0 else z1 - 0.02) if along else lerpf(z0 + 0.2, z1 - 0.2, fmod(t * 3.7, 1.0))
		MeshKit.sphere(b, Transform3D(Basis().scaled(Vector3(1.0, 0.6, 1.0)), Vector3(x, -0.02, z)), 0.04 + 0.02 * sin(k * 1.7), speck, 6, 3)
	_board.mesh = b.commit()
	_board.material_override = _mats["clay"]


func _tile(b: MeshKit.Builder, r: Rect2, col: Color, y: float) -> void:
	var c: Vector3 = to_world(r.get_center())
	var zs: float = 1.0 / sin_p()
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(c.x, y - 0.02, c.z)), Vector3(0.88, 0.04, 0.88 * zs), 0.02, col, 1)


func _build_banners() -> void:
	var w: WarDef = run.war
	var right: float = to_world(slot_rect(w.cols - 1).end).x
	for i: int in _banners.size():
		var enemy: bool = i == run.war.lives
		var bn: MeshInstance3D = _banners[i] as MeshInstance3D
		bn.mesh = _banner_mesh(enemy)
		var anchor: Vector3
		if enemy:
			anchor = to_world(enemy_rect((w.rows - 1) * w.cols + w.cols - 1).get_center())
			anchor.x = right + 0.34
		else:
			var r: Rect2 = slot_rect(w.cols - 1)
			anchor = to_world(r.get_center())
			anchor.x = right + 0.24 + 0.16 * float(i % 2)
			anchor.z += (float(i) - 1.0) * 0.5 / sin_p()
		bn.position = anchor
		bn.set_meta("home", anchor)


func _banner_mesh(enemy: bool) -> ArrayMesh:
	var design: String = str(style.get("banner", "plain"))
	var key: String = "banner:%d:%s" % [int(enemy), design]
	return MeshKit.cached(key, func() -> ArrayMesh:
		var b: MeshKit.Builder = MeshKit.Builder.new()
		var cloth: Color = Ui.ENEMY if enemy else Ui.ALLY
		MeshKit.rod(b, Transform3D.IDENTITY, Vector3.ZERO, Vector3(0, 0.78, 0), 0.016, UnitFigure.WOOD, 6)
		MeshKit.sphere(b, Transform3D(Basis(), Vector3(0, 0.79, 0)), 0.03, UnitFigure.STUD, 8, 4)
		var cols: int = 8
		var rows: int = 6
		var wdt: float = 0.3
		var hgt: float = 0.3
		var top: float = 0.76
		var dir: float = -1.0 if enemy else 1.0
		var base: int = -1
		for j: int in rows + 1:
			for i: int in cols + 1:
				var u: float = float(i) / cols
				var v: float = float(j) / rows
				var tail: float = 0.0
				if i == cols:
					tail = absf(v - 0.5) * 0.12
				var p: Vector3 = Vector3(dir * (0.01 + u * wdt - tail), top - v * hgt, 0)
				var col: Color = _banner_colour(design, cloth, u, v)
				var idx: int = b.add(p, Vector3.BACK, col, Vector2(u, v))
				if base < 0:
					base = idx
		for j: int in rows:
			for i: int in cols:
				var a: int = base + j * (cols + 1) + i
				if enemy:
					b.quad(a, a + cols + 1, a + cols + 2, a + 1)
				else:
					b.quad(a, a + 1, a + cols + 2, a + cols + 1)
		return b.commit())


static func _banner_colour(design: String, cloth: Color, u: float, v: float) -> Color:
	match design:
		"chevron":
			if absf(v - 0.55 + absf(u - 0.5) * 0.6) < 0.1:
				return UnitFigure.STUD
		"tower":
			if u > 0.3 and u < 0.7 and v > 0.25 and v < 0.8:
				return Color("#f2f2f6") if not (v < 0.38 and int(u * 10.0) % 2 == 0) else cloth
	return cloth


# Sync -------------------------------------------------------------------------------------

func _lineup_now() -> Array:
	if _lineup_round != run.round:
		_lineup_round = run.round
		_lineup = run.enemy_for_round(run.round)
	return _lineup


func _sync() -> void:
	if battle == null or _standing < 0:
		_standing = maxi(run.lives, 0)
	if _figs.is_empty() or size.x <= 1.0:
		return
	for i: int in run.slots.size():
		var p: Piece = run.slots[i]
		_set_fig(i, p.def if p != null else null, p.star if p != null else 1, false, _place_center(0, i))
	var enemy: Array = _lineup_now()
	if battle != null:
		enemy = []
		enemy.resize(run.field_size())
		for f: Battle.Fighter in battle.fighters:
			if f.side == 1:
				enemy[f.row * run.war.cols + f.col] = Piece.new(f.def, f.star)
	for i: int in run.field_size():
		var e: Piece = enemy[i]
		_set_fig(ENEMY_BASE + i, e.def if e != null else null, e.star if e != null else 1, true, _place_center(1, i))


func _set_fig(index: int, def: UnitDef, star: int, enemy: bool, home: Vector3) -> void:
	var f: Fig = _figs[index]
	f.home = home
	if def == null:
		f.shown = false
		f.key = ""
		return
	var key: String = "%s:%d" % [def.id, star]
	if key != f.key:
		f.key = key
		f.node.mesh = UnitFigure.mesh(def, star, enemy, style)
		f.node.set_surface_override_material(0, _mats["clay"])
		f.node.set_surface_override_material(1, _mats["glow"])
		f.height = UnitFigure.height(star)
		f.dead = false
		f.fall = 0.0
	f.shown = true


func _changed() -> void:
	_sync()
	if _overlay != null:
		_overlay.queue_redraw()


func _on_focus(index: int, enemy: bool) -> void:
	_focus = index
	_focus_enemy = enemy


# Events -----------------------------------------------------------------------------------

func effects_clock() -> EffectsClock:
	return _clock


func _drop_back(slot: int, from: Vector2) -> void:
	var f: Fig = _figs[slot]
	f.back = 1.0
	f.back_from = to_world(from, DRAG_HEIGHT)


func land(slot: int) -> void:
	super.land(slot)
	var f: Fig = _figs[slot]
	f.drop = 1.0
	f.dust = true


func merge_into(slot: int, sources: Array[int]) -> void:
	super.merge_into(slot, sources)
	var f: Fig = _figs[slot]
	var calm: bool = Ui.reduce_motion()
	for k: int in sources:
		if not calm:
			_fx.stream(_figs[k].home, f.home, Ui.GOLD, 6, 0.22)
	f.pop_delay = 0.0 if calm else 0.22
	f.pop = 1.0
	var p: Piece = run.slots[slot]
	if p != null and p.star >= 3:
		_clock.hit_stop(0.08)
		_clock.add_trauma(0.3)


func start_battle(b: Battle) -> void:
	_hop = 0.0
	_felled = 0
	_fx.clear()
	for n: Dictionary in _numbers:
		n["t"] = 0.0
	super.start_battle(b)
	for f: Fig in _figs:
		f.dead = false
		f.fall = 0.0
		f.pending = false


func end_battle() -> void:
	super.end_battle()
	_fx.clear()
	for n: Dictionary in _numbers:
		n["t"] = 0.0
	for f: Fig in _figs:
		f.dead = false
		f.fall = 0.0
		f.lunge = 0.0
		f.flash = 0.0
		f.pending = false


func celebrate() -> void:
	_cheer = 1.0
	if not Ui.reduce_motion():
		_hop = 1.0
		var c: Vector3 = to_world(Vector2(size.x * 0.5, slot_rect(0).position.y))
		_fx.confetti(c, 1.6, 40)


func banner_lost(standing: int) -> void:
	_standing = standing
	if standing >= 0 and standing < _banner_fall.size():
		_banner_fall[standing] = 0.001


func add_events(events: Array[Dictionary]) -> void:
	var calm: bool = Ui.reduce_motion()
	var cast: Dictionary = {}
	for e: Dictionary in events:
		var a: Battle.Fighter = e["from"]
		var b: Battle.Fighter = e["to"]
		var fa: Fig = _fig_of(a)
		var fb: Fig = _fig_of(b)
		var heal: bool = bool(e["heal"])
		var amount: int = int(round(float(e["amount"])))
		var first: bool = not cast.has(a)
		cast[a] = true
		if heal:
			fb.flash = 0.6
			if not calm:
				_fx.rise(fb.home + Vector3(0, 0.1, 0), Ui.GOOD, 5)
			Sfx.play("heal", randf_range(0.95, 1.05))
			_number(fb, amount, true)
			continue
		if first and not calm:
			fa.lunge = 1.0
			fa.dir = (fb.home - fa.home).normalized()
		var dead_now: bool = not b.alive and not fb.dead
		if dead_now:
			fb.dead = true
		if a.def.role == UnitDef.Role.RANGED and first and not calm:
			var from: Vector3 = fa.home + Vector3(0, fa.height * 0.7, 0)
			var to: Vector3 = fb.home + Vector3(0, fb.height * 0.5, 0)
			if dead_now:
				fb.pending = true
			_fx.arrow(from, to, 0.2, _impact.bind(fb, amount, dead_now, b.side, false))
			continue
		if a.def.role == UnitDef.Role.SPLASH and first and not calm:
			_fx.ring(fb.home, Color("#ffb04a"), 0.75)
			_fx.burst(fb.home + Vector3(0, 0.15, 0), Color("#ff8a3a"), 8, 0.9, 0.7, 0.45, 0.04)
		_impact(fb, amount, dead_now, b.side, true)


## A hit lands: flash, sparks, number and maybe a fall.
func _impact(fb: Fig, amount: int, dead_now: bool, side: int, melee: bool) -> void:
	fb.flash = 1.0
	Sfx.play("hit", randf_range(0.92, 1.08))
	if not Ui.reduce_motion() and melee:
		_fx.burst(fb.home + Vector3(0, fb.height * 0.5, 0), Color("#f2f2f6"), 3, 0.7, 0.5, 0.25, 0.03)
	_number(fb, amount, false)
	if dead_now:
		fb.pending = false
		fb.fall = 1.0
		Sfx.play("fall", Sfx.chain_pitch(_felled) if side == 1 else 0.9)
		if side == 1:
			_felled += 1
		Sfx.haptic("thud" if side == 0 else "tick")
		_clock.hit_stop(0.06)
		_clock.add_trauma(0.25)
		if not Ui.reduce_motion():
			_fx.burst(fb.home + Vector3(0, 0.08, 0), Color("#c9c4d6"), 6, 0.5, 0.3, 0.5, 0.05, 0.3)


func _number(fb: Fig, amount: int, heal: bool) -> void:
	if amount <= 0:
		return
	var slot: Dictionary = _numbers[0]
	for n: Dictionary in _numbers:
		if float(n["t"]) <= 0.0:
			slot = n
			break
		if float(n["t"]) < float(slot["t"]):
			slot = n
	slot["t"] = 1.0
	slot["at"] = fb.home + Vector3(randf_range(-0.22, 0.22), fb.height + randf_range(0.25, 0.4), 0)
	slot["text"] = ("+%d" % amount) if heal else str(amount)
	slot["heal"] = heal


func _fig_of(f: Battle.Fighter) -> Fig:
	var index: int = f.row * run.war.cols + f.col
	return _figs[index + (ENEMY_BASE if f.side == 1 else 0)]


func is_busy() -> bool:
	for f: Fig in _figs:
		if f.drop > 0.0 or f.pop > 0.0 or f.back > 0.0:
			return true
	return _hop > 0.0 or _fx.busy()


# Frame ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _figs.is_empty():
		return
	if _watch != null:
		match _watch.sample(delta * 1000.0):
			"down":
				Save.set_value(Quality.AUTO_KEY, _watch.level)
				apply_quality(_watch.level)
				quality_lowered.emit(_watch.level)
			"offer":
				Save.set_value("simple_offer", "asked")
				simple_offered.emit()
	var d: float = _clock.advance(delta)
	_time += d
	var calm: bool = Ui.reduce_motion()
	_clock.calm = calm
	var sh: Vector3 = _clock.shake()
	_camera.h_offset = sh.x
	_camera.v_offset = sh.y
	_camera.rotation.z = deg_to_rad(sh.z)
	if battle != null:
		# A skipped battle sends no events: units that fell are simply gone.
		for fi: Battle.Fighter in battle.fighters:
			var fg: Fig = _fig_of(fi)
			if not fi.alive and not fg.dead:
				fg.dead = true
				fg.fall = 0.0
	var shadow_mm: MultiMesh = _shadows.multimesh
	var ns: int = 0
	for i: int in _figs.size():
		var f: Fig = _figs[i]
		_tick_fig(f, d)
		var visible_now: bool = f.shown and not (f.dead and f.fall <= 0.0 and not f.pending)
		f.node.visible = visible_now
		if not visible_now:
			continue
		var pos: Vector3 = f.home
		var sc: Vector3 = Vector3.ONE
		var basis: Basis = Basis()
		if i == _drag_slot:
			pos = to_world(_drag_pos - Vector2(0, LIFT), DRAG_HEIGHT)
			sc = Vector3(1.08, 1.08, 1.08)
		elif i == _press_slot and _drag_slot < 0 and battle == null:
			pos.y += 0.06
			sc = Vector3(1.04, 0.94, 1.04)
		if f.back > 0.0:
			pos = f.home.lerp(f.back_from, f.back * f.back)
		if f.drop > 0.0:
			var t: float = 1.0 - f.drop
			pos.y += (1.0 - _ease_out_bounce(t)) * 0.6 if not calm else 0.0
		if f.pop > 0.0 and f.pop_delay <= 0.0 and not calm:
			var k: float = sin(f.pop * PI)
			sc = Vector3(1.0 + 0.16 * k, 1.0 + 0.24 * k, 1.0 + 0.16 * k)
		if f.lunge > 0.0:
			var k: float = sin(f.lunge * PI)
			pos += f.dir * 0.2 * k
			pos.y += 0.05 * k
			sc = Vector3(1.0 - 0.06 * k, 1.0 + 0.1 * k, 1.0 - 0.06 * k)
		if _hop > 0.0 and i < ENEMY_BASE and not f.dead and battle != null:
			var h: float = absf(sin(_hop * PI * 2.0))
			pos.y += h * 0.12
			sc = Vector3(1.0 - 0.05 * h, 1.0 + 0.08 * h, 1.0 - 0.05 * h)
		if _idle and not calm and battle == null and f.drop <= 0.0 and f.pop <= 0.0:
			sc.y *= 1.0 + 0.018 * sin(_time * 2.2 + float(i) * 1.7)
		if f.dead:
			var k: float = 1.0 - f.fall
			if not calm:
				basis = Basis(Vector3.RIGHT if i >= ENEMY_BASE else Vector3.LEFT, k * PI * 0.45)
				pos.y -= k * 0.05
			f.node.transparency = k
		else:
			f.node.transparency = 0.0
		if i == selected and battle == null:
			pos.y += 0.06
		f.node.transform = Transform3D(basis.scaled(sc), pos)
		f.node.material_overlay = _mats["flash"] if f.flash > 0.45 else null
		if ns < shadow_mm.instance_count:
			var lift: float = maxf(pos.y, 0.0)
			var s: float = 0.78 * (1.0 - clampf(lift, 0.0, 0.6))
			var ground: Vector3 = Vector3(pos.x, 0.004, pos.z)
			shadow_mm.set_instance_transform(ns, Transform3D(Basis().scaled(Vector3(s, 1, s * 0.9)), ground))
			shadow_mm.set_instance_color(ns, Color(1, 1, 1, (1.0 - clampf(lift, 0.0, 0.6)) * (1.0 - f.node.transparency)))
			ns += 1
	shadow_mm.visible_instance_count = ns
	_hop = maxf(0.0, _hop - d / 0.8)
	_cheer = maxf(0.0, _cheer - d / 1.2)
	(_mats["banner"] as ShaderMaterial).set_shader_parameter("amp", _banner_amp * (1.0 + 2.0 * _cheer) if not calm else 0.0)
	_fx.update(d)
	for n: Dictionary in _numbers:
		if float(n["t"]) > 0.0:
			n["t"] = float(n["t"]) - d / 0.7
			if not calm:
				n["at"] = (n["at"] as Vector3) + Vector3(0, 0.35 * d, 0)
	_update_marks()
	_update_banners(d)
	_overlay.queue_redraw()


func _tick_fig(f: Fig, delta: float) -> void:
	var was_dropping: bool = f.drop > 0.0
	f.drop = maxf(0.0, f.drop - delta / 0.32)
	if was_dropping and f.drop <= 0.0 and f.dust:
		f.dust = false
		if not Ui.reduce_motion():
			_fx.burst(f.home + Vector3(0, 0.03, 0), Color("#d8ccb4"), 6, 0.6, 0.2, 0.35, 0.035, 0.2)
	if f.pop_delay > 0.0:
		f.pop_delay -= delta
		if f.pop_delay <= 0.0 and not Ui.reduce_motion():
			_fx.ring(f.home, Ui.GOLD, 0.6)
			_fx.burst(f.home + Vector3(0, 0.2, 0), Ui.GOLD, 10, 1.0, 0.9, 0.5)
	else:
		f.pop = maxf(0.0, f.pop - delta / 0.26)
	f.back = maxf(0.0, f.back - delta / Ui.BASE)
	f.lunge = maxf(0.0, f.lunge - delta / (Ui.FAST * 1.5))
	f.flash = maxf(0.0, f.flash - delta / (Ui.FAST * 1.5))
	if f.dead and f.fall > 0.0:
		f.fall = maxf(0.0, f.fall - delta / Ui.SLOW)


static func _ease_out_bounce(t: float) -> float:
	if t < 1.0 / 2.75:
		return 7.5625 * t * t
	if t < 2.0 / 2.75:
		t -= 1.5 / 2.75
		return 7.5625 * t * t + 0.75
	if t < 2.5 / 2.75:
		t -= 2.25 / 2.75
		return 7.5625 * t * t + 0.9375
	t -= 2.625 / 2.75
	return 7.5625 * t * t + 0.984375


func _update_marks() -> void:
	var mm: MultiMesh = _marks.multimesh
	var n: int = 0
	var editing: bool = _can_edit()
	var mover: int = _drag_slot if _drag_slot >= 0 else selected
	var zs: float = 1.0 / sin_p()
	for i: int in run.slots.size():
		var col: Color = Color(0, 0, 0, 0)
		if editing and i == selected:
			col = Ui.GOLD
		elif editing and _drag_slot >= 0 and i == _hover:
			col = Color(Ui.TEXT, 0.9)
		elif editing and mover >= 0 and i != mover:
			col = Color(Ui.ALLY, 0.55)
		elif editing and hint_front and i < run.war.cols and run.slots[i] == null:
			col = Color(Ui.GOLD, 0.45 + 0.4 * sin(_time * 5.0))
		if _focus == i and not _focus_enemy:
			col = Ui.TEXT
		if col.a <= 0.0 or n >= mm.instance_count:
			continue
		var c: Vector3 = to_world(slot_rect(i).get_center())
		mm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(1, 1, zs)), Vector3(c.x, 0.006, c.z)))
		mm.set_instance_color(n, col)
		n += 1
	if _focus >= 0 and _focus_enemy and n < mm.instance_count:
		var c: Vector3 = to_world(enemy_rect(_focus).get_center())
		mm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(1, 1, zs)), Vector3(c.x, 0.006, c.z)))
		mm.set_instance_color(n, Ui.TEXT)
		n += 1
	mm.visible_instance_count = n


func _update_banners(delta: float) -> void:
	var lives: int = _standing
	for i: int in _banners.size():
		var bn: Node3D = _banners[i]
		if not bn.has_meta("home"):
			continue
		var home: Vector3 = bn.get_meta("home")
		if i < run.war.lives:
			var standing: bool = i < lives
			if not standing and _banner_fall[i] <= 0.0:
				_banner_fall[i] = 1.0
			if standing:
				_banner_fall[i] = 0.0
			if _banner_fall[i] > 0.0 and _banner_fall[i] < 1.0:
				_banner_fall[i] = minf(1.0, _banner_fall[i] + delta / 0.9)
			var k: float = _banner_fall[i]
			var tip: float = (1.0 - pow(1.0 - k, 3.0)) * PI * 0.48 if not Ui.reduce_motion() else (PI * 0.48 if k > 0.0 else 0.0)
			var lift: float = absf(sin(_hop * PI)) * 0.06 if standing else 0.0
			bn.transform = Transform3D(Basis(Vector3.BACK, -tip), home + Vector3(0, lift, 0))
			(bn as MeshInstance3D).transparency = 0.45 * k
		else:
			bn.position = home


# Overlay ----------------------------------------------------------------------------------

func _draw_overlay() -> void:
	var font: Font = get_theme_default_font()
	var w: WarDef = run.war
	var small: int = Ui.fs(Ui.FONT_CAPTION)
	var enemy_top: Rect2 = enemy_rect(w.cols * (w.rows - 1))
	var head: String = Strings.ENEMY_ZONE % (shown_round if battle != null else run.round)
	_text(font, Vector2(0, enemy_top.position.y - _cell * 0.16), head, size.x, small, Ui.ENEMY.lightened(0.25))
	var bench0: Rect2 = slot_rect(run.field_size())
	_text(font, Vector2(0, bench0.position.y - _cell * 0.18), Strings.BENCH, size.x, small, Ui.MUTED)
	for row: int in w.rows:
		var name: String = Strings.FRONT if row == 0 else Strings.BACK_ROW
		var own: Rect2 = slot_rect(row * w.cols)
		var their: Rect2 = enemy_rect(row * w.cols)
		var gx: float = own.position.x - GUTTER
		_overlay.draw_string(font, Vector2(gx, own.get_center().y + small * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, GUTTER - 8, small - 4, Ui.MUTED)
		_overlay.draw_string(font, Vector2(gx, their.get_center().y + small * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, GUTTER - 8, small - 4, Ui.MUTED)
	if battle != null:
		for fi: Battle.Fighter in battle.fighters:
			if not fi.alive:
				continue
			var fg: Fig = _fig_of(fi)
			var top: Vector2 = to_screen(fg.home + Vector3(0, fg.height + 0.08, 0))
			var bar: Rect2 = Rect2(top + Vector2(-_cell * 0.34, -16), Vector2(_cell * 0.68, 14))
			_overlay.draw_rect(bar.grow(3), Color(Ui.BG, 0.85))
			_overlay.draw_rect(Rect2(bar.position, Vector2(bar.size.x * fi.hp / fi.max_hp, bar.size.y)), Ui.GOOD if fi.side == 0 else Ui.BAD)
	var nsz: int = Ui.fs(Ui.FONT_SMALL)
	for n: Dictionary in _numbers:
		var t: float = float(n["t"])
		if t <= 0.0:
			continue
		var at: Vector2 = to_screen(n["at"]) - Vector2(100, 0)
		var col: Color = Ui.GOOD if bool(n["heal"]) else Ui.TEXT
		_overlay.draw_string_outline(font, at, str(n["text"]), HORIZONTAL_ALIGNMENT_CENTER, 200, nsz, 10, Color(Ui.BG, minf(1.0, t * 2.0)))
		_overlay.draw_string(font, at, str(n["text"]), HORIZONTAL_ALIGNMENT_CENTER, 200, nsz, Color(col, minf(1.0, t * 2.0)))
	if battle == null and _drag_slot >= 0 and _over_sell:
		var at: Vector2 = _drag_pos - Vector2(0, LIFT + _cell * 0.6)
		_text(font, at - Vector2(size.x * 0.5, 0), Strings.SELL % (run.slots[_drag_slot] as Piece).value(), size.x, small, Ui.BAD.lightened(0.3))


func _text(font: Font, at: Vector2, s: String, width: float, fsize: int, col: Color) -> void:
	_overlay.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, 8, Color(Ui.BG, 0.8))
	_overlay.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, col)
