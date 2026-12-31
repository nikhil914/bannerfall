class_name WarStage3D
extends WarStage
## The field as a tabletop diorama: a grass plateau with a dirt line between the two sides,
## a wooden bench ledge in front, clay units on team plinths and cloth banners. A unit is a
## picture that faces the camera on a real 3D plinth, or a MeshKit figure when it has none.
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
const PLINTH_TOP: float = 0.09
## Pictures stand a little in front of the plinth's middle, which looks centred from above.
const PICTURE_FORWARD: float = 0.1
## Top of the health bar above a picture's foot point, in cells: over the hat, below the stars
## of the row behind.
const BAR_RISE: float = 0.79
const ENEMY_BASE: int = 12
const MERGE_SLIDE: float = 0.22
const MAX_NUMBERS: int = 8
const STEEL_LIGHT: Color = Color("#e4f0ff")
const SPARK: Color = Color("#ffe9a8")
const DUST: Color = Color("#d8ccb4")
const FIRE: Color = Color("#ff7a2a")
const FIRE_CORE: Color = Color("#ffe08a")
const LEAF: Color = Color("#8fe36a")
const LEAF_DARK: Color = Color("#5fae3c")
const SHADOW: Color = Color("#4a2a78")
const CUT: Color = Color("#c9a4ff")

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
## One batch of plinths per side and star: yours at star - 1, enemies three further on.
var _plinths: Array[MultiMeshInstance3D] = []
## Picture materials by unit id; null for a unit without a picture.
var _pictures: Dictionary = {}
var _banners: Array[Node3D] = []
var _banner_fall: Array[float] = []
var _overlay: Control
var _mats: Dictionary = {}
## Fades acts and looks to the side out when a battle starts, 1 to 0.
var _acts: float = 1.0
var _swing: float = 0.0
var _drag_x: float = NAN
var _greeted: int = -1
var _quad: ArrayMesh = UnitPicture.quad()
var _layout_key: String = ""
var _time: float = 0.0
var _hop: float = 0.0
var _focus: int = -1
var _focus_enemy: bool = false
var _lineup: Array = []
var _lineup_round: int = -1
var _bar_back: StyleBoxFlat = Ui.box(Color(Ui.BG, 0.9), 11)
var _bar_own: StyleBoxFlat = Ui.box(Ui.GOOD, 7)
var _bar_enemy: StyleBoxFlat = Ui.box(Ui.BAD, 7)
var _clock: EffectsClock = EffectsClock.new()
var _fx: StageFx
var _numbers: Array[Dictionary] = []
## Hits and effects on their way: {"t": seconds left, "call": Callable}.
var _queue: Array[Dictionary] = []
var _felled: int = 0
var _cheer: float = 0.0
var _look: VisualDef = Quality.visuals()
## Strength of breathing and waving at this quality level, 0 for none.
var _idle: float = 1.0
var _banner_amp: float = 0.05
## Glow of your banners after one was raised, 1 down to 0.
var _pulse: float = 0.0
## Banners shown standing. During a battle the run already counts its result, so this only
## drops when the view says a banner fell.
var _standing: int = -1
var _watch: QualityWatch


## Animation state of one figure.
class Fig:
	extends RefCounted
	## The figure, or a quad with the unit's picture.
	var node: MeshInstance3D
	## Its own copy, so the pose, glow and fade are its own.
	var mat: ShaderMaterial
	var picture: bool = false
	var star: int = 1
	var key: String = ""
	var home: Vector3 = Vector3.ZERO
	var yaw: float = 0.0
	var shown: bool = false
	var drop: float = 0.0
	var pop: float = 0.0
	var back: float = 0.0
	var back_from: Vector3 = Vector3.ZERO
	var swing: UnitFight.Swing = UnitFight.Swing.new()
	var flash: float = 0.0
	var flash_col: Color = Color.WHITE
	## Glow after a merge or a raised banner, 1 down to 0.
	var glow: float = 0.0
	var glow_col: Color = Ui.GOLD
	var shown_glow: Color = Color(0, 0, 0, 0)
	var fall: float = 0.0
	var dead: bool = false
	## Slides into a merge at gather_to, 1 down to 0, while the place is already empty.
	var gather: float = 0.0
	var gather_to: Vector3 = Vector3.ZERO
	## Moves over from another place in an arc.
	var hop: float = 0.0
	var hop_from: Vector3 = Vector3.ZERO
	var solid: float = 1.0
	## How far the attack has carried it from its place; the health bar goes along.
	var moved: Vector3 = Vector3.ZERO
	var height: float = 0.6
	var pop_delay: float = 0.0
	var dust: bool = false
	## Pushed back by a hit, 1 down to 0, away from the attacker.
	var recoil: float = 0.0
	var recoil_dir: Vector3 = Vector3.ZERO
	var recoil_power: float = 1.0
	## Holds the shield up against a hit, 1 down to 0.
	var guard: float = 0.0
	## Does its act at once, 1 down to 0, when it is picked.
	var greet: float = 0.0
	var pose: UnitLife.Pose = UnitLife.Pose.new()
	var shown_body: Color = Color(0, 0, 0, 0)
	var shown_head: Color = Color(0, 0, 0, 0)
	var unit: String = ""
	var role: int = 0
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
	_idle = float(p["idle"])
	_clock.calm = Ui.reduce_motion()
	_clock.shake_level = clampi(int(Save.get_value("shake", 2)), 0, 2)
	for i: int in MAX_NUMBERS:
		_numbers.append({"t": 0.0})
	var we: WorldEnvironment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = style["sky"]
	# Fill light comes from the clay shader, so the environment adds none.
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = _env
	_world.add_child(we)
	_sun = ClayKit.key_light(bool(p["shadows"]))
	_world.add_child(_sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.rotation_degrees = Vector3(-PITCH_DEG, 0, 0)
	_camera.near = 0.1
	_camera.far = 60.0
	_world.add_child(_camera)
	_board = MeshInstance3D.new()
	_board.cast_shadow = _caster(bool(p["shadows"]))
	_world.add_child(_board)
	# Under each plinth and again under the feet.
	_shadows = _multi(MeshKit.blob_shadow_quad(), 44, _mats["shadow"])
	var fb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.frame(fb, Transform3D.IDENTITY, 0.46, 0.07, Color.WHITE)
	_marks = _multi(fb.commit(), 24, _mats["fx"])
	# Ground marks go under the pictures, whatever their distance.
	_shadows.sorting_offset = -20.0
	_marks.sorting_offset = -10.0
	for i: int in 6:
		var pl: MultiMeshInstance3D = _multi(UnitFigure.plinth(i % 3 + 1, i >= 3, style), 12, _mats["clay"])
		pl.cast_shadow = _caster(bool(p["shadows"]))
		_plinths.append(pl)
	for i: int in ENEMY_BASE + run.field_size():
		var f: Fig = Fig.new()
		f.node = MeshInstance3D.new()
		f.node.cast_shadow = _caster(bool(p["shadows"]))
		f.node.visible = false
		_world.add_child(f.node)
		_figs.append(f)
	_fx = StageFx.new(_world, _mats["fx"])
	_fx.budget = float(p["particles"])
	_fx.face = _camera.basis.orthonormalized()
	for i: int in run.war.lives + 1:
		var bn: MeshInstance3D = MeshInstance3D.new()
		bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bn.material_override = _mats["enemy_banner" if i == run.war.lives else "banner"]
		_world.add_child(bn)
		_banners.append(bn)
		_banner_fall.append(0.0)


static func _caster(on: bool) -> GeometryInstance3D.ShadowCastingSetting:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Applies a graphics level to the running scene.
func apply_quality(level: int) -> void:
	quality = level
	var p: Dictionary = Quality.params(level)
	var shadows: bool = bool(p["shadows"])
	_vp.msaa_3d = Viewport.MSAA_2X if bool(p["msaa"]) else Viewport.MSAA_DISABLED
	_vp.scaling_3d_scale = float(p["scale"])
	ClayKit.set_shadows(_sun, shadows)
	_board.cast_shadow = _caster(shadows)
	for f: Fig in _figs:
		f.node.cast_shadow = _caster(shadows and not f.picture)
		if f.mat != null and not f.picture:
			f.mat.set_shader_parameter("rim_strength", float(p["rim"]))
	for pl: MultiMeshInstance3D in _plinths:
		pl.cast_shadow = _caster(shadows)
	(_mats["clay"] as ShaderMaterial).set_shader_parameter("rim_strength", float(p["rim"]))
	_fx.budget = float(p["particles"])
	_idle = float(p["idle"])
	_banner_amp = 0.05 * _idle


func _make_materials(p: Dictionary) -> void:
	_mats["clay"] = ClayKit.clay(float(p["rim"]))
	_mats["ground"] = ClayKit.ground(style["sky"], Vector2(4, 4))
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
	_banner_amp = 0.05 * float(p["idle"])
	for key: String in ["banner", "enemy_banner"]:
		_mats[key] = ClayKit.cloth(0.0 if Ui.reduce_motion() else _banner_amp)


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
	var ground: ShaderMaterial = _mats["ground"]
	ground.set_shader_parameter("edge_half", Vector2(size.x, size.y * zs) * 0.5 / cell())
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(0, -0.55, (z0 + z1) * 0.5 + 3.0)), Vector3(tw, 0.2, (z1 - z0) + 30.0), 0.05, style["table"], 1)
	# Plateau: earth sides, grass top.
	var pc: Vector3 = Vector3((x0 + x1) * 0.5, -0.2, (z0 + z1) * 0.5)
	MeshKit.rounded_box(b, Transform3D(Basis(), pc), Vector3(x1 - x0, 0.36, z1 - z0), 0.09, side)
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(pc.x, -0.045, pc.z)), Vector3(x1 - x0 - 0.04, 0.06, z1 - z0 - 0.04), 0.03, grass.darkened(0.16))
	# Dirt line between the sides.
	var mid_y: float = (enemy_rect(0).end.y + slot_rect(0).position.y) * 0.5
	var mz: float = to_world(Vector2(0, mid_y)).z
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(pc.x, -0.012, mz)), Vector3(x1 - x0 - 0.2, 0.03, 0.14 * zs), 0.012, style["dirt"])
	for k: int in 7:
		var x: float = lerpf(x0 + 0.3, x1 - 0.3, float(k) / 6.0)
		MeshKit.sphere(b, Transform3D(Basis().scaled(Vector3(1.4, 0.5, 1.0)), Vector3(x, 0.0, mz + sin(k * 2.3) * 0.05)), 0.03, (style["dirt"] as Color).darkened(0.2), 6, 3)
	# Tiles.
	for i: int in run.field_size():
		# Two close shades in a checker, so places read without outlines.
		var odd: bool = (i / w.cols + i % w.cols) % 2 == 1
		_tile(b, enemy_rect(i), _shade(style["grass_enemy"], odd), 0.0)
		_tile(b, slot_rect(i), _shade(grass, odd), 0.0)
	# Bench ledge with slots.
	var b0: Vector3 = to_world(slot_rect(run.field_size()).position)
	var b1: Vector3 = to_world(slot_rect(run.slots.size() - 1).end)
	var bc: Vector3 = Vector3((b0.x + b1.x) * 0.5, -0.12, (b0.z + b1.z) * 0.5)
	var wood: Color = Color("#b98149")
	MeshKit.rounded_box(b, Transform3D(Basis(), bc), Vector3(b1.x - b0.x + 0.2, 0.22, b1.z - b0.z + 0.2 * zs), 0.07, wood)
	for i: int in range(run.field_size(), run.slots.size()):
		_tile(b, slot_rect(i), wood.darkened(0.2), 0.0)
	# A few grass clumps on the front and back edges; the sides stay clean.
	var speck: Color = style["speck"]
	for k: int in 6:
		var x: float = lerpf(x0 + 0.25, x1 - 0.25, fmod(float(k) * 0.37 + 0.08, 1.0))
		var z: float = z0 + 0.06 if k % 2 == 0 else z1 - 0.05
		for dx: float in [-1.0, 0.0, 1.0]:
			MeshKit.sphere(b, Transform3D(Basis(), Vector3(x + dx * 0.055, -0.03, z)), 0.05 - 0.012 * absf(dx), speck, 8, 4)
	_board.mesh = b.commit()
	_board.material_override = _mats["ground"]


static func _shade(c: Color, odd: bool) -> Color:
	return c.darkened(0.045) if odd else c.lightened(0.05)


func _tile(b: MeshKit.Builder, r: Rect2, col: Color, y: float) -> void:
	var c: Vector3 = to_world(r.get_center())
	var zs: float = 1.0 / sin_p()
	MeshKit.rounded_box(b, Transform3D(Basis(), Vector3(c.x, y - 0.02, c.z)), Vector3(0.93, 0.05, 0.93 * zs), 0.025, col, 1)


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
			anchor.x = right + 0.42
		else:
			var r: Rect2 = slot_rect(w.cols - 1)
			anchor = to_world(r.get_center())
			anchor.x = right + 0.22 + 0.08 * float(i % 2)
			anchor.z += (float(i) - 1.0) * 0.5 / sin_p()
		bn.position = anchor
		bn.set_meta("home", anchor)


func _banner_mesh(enemy: bool) -> ArrayMesh:
	var design: String = str(style.get("banner", "plain"))
	var key: String = "banner:%d:%s" % [int(enemy), design]
	return MeshKit.cached(key, func() -> ArrayMesh:
		var b: MeshKit.Builder = MeshKit.Builder.new()
		var cloth: Color = Ui.ENEMY if enemy else Ui.ALLY
		MeshKit.rod(b, Transform3D.IDENTITY, Vector3(0, -0.45, 0), Vector3(0, 0.78, 0), 0.026, UnitFigure.WOOD, 8)
		MeshKit.sphere(b, Transform3D(Basis(), Vector3(0, 0.8, 0)), 0.045, UnitFigure.STUD, 10, 5)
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
					b.quad(a, a + 1, a + cols + 2, a + cols + 1)
				else:
					b.quad(a, a + cols + 1, a + cols + 2, a + 1)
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
		f.star = star
		f.unit = def.id
		f.role = def.role
		var pic: ShaderMaterial = _picture(def)
		f.picture = pic != null
		if f.picture:
			f.node.mesh = _quad
			_own_material(f, pic)
			f.height = _picture_height(star)
		else:
			f.node.mesh = UnitFigure.mesh(def, star, enemy, style)
			_own_material(f, _mats["clay"])
			f.height = UnitFigure.height(star)
		f.node.cast_shadow = _caster(bool(Quality.params(quality)["shadows"]) and not f.picture)
		f.dead = false
		f.fall = 0.0
	f.shown = true
	f.gather = 0.0


## Gives a figure a fresh copy of a material, which starts with no pose, no glow and solid.
func _own_material(f: Fig, from: ShaderMaterial) -> void:
	f.mat = from.duplicate()
	f.node.material_override = f.mat
	f.shown_body = Color(0, 0, 0, 0)
	f.shown_head = Color(0, 0, 0, 0)
	f.shown_glow = Color(0, 0, 0, 0)
	f.solid = 1.0


func _picture(def: UnitDef) -> ShaderMaterial:
	if not _pictures.has(def.id):
		var tex: Texture2D = UnitPicture.texture(def)
		_pictures[def.id] = UnitPicture.material(def.id, tex, int(style.get("paint", 0))) if tex != null else null
	return _pictures[def.id]


func _picture_side(star: int) -> float:
	return _look.picture_size * (1.0 + _look.picture_star * float(star - 1))


## World height whose top lands on the top of the picture on screen.
func _picture_height(star: int) -> float:
	return PLINTH_TOP + (UnitPicture.FEET - UnitPicture.TOP) * _picture_side(star) / cos_p()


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
	if _moved_from >= 0 and _moved_from != slot and not Ui.reduce_motion():
		_hop_over(f, _figs[_moved_from].home)
		# The unit that stood here swaps over.
		if run.slots[_moved_from] != null:
			_hop_over(_figs[_moved_from], f.home)
		return
	f.drop = 1.0
	f.dust = true


func _hop_over(f: Fig, from: Vector3) -> void:
	f.hop = 1.0
	f.hop_from = from
	f.dust = true


func merge_into(slot: int, sources: Array[int]) -> void:
	super.merge_into(slot, sources)
	var f: Fig = _figs[slot]
	var calm: bool = Ui.reduce_motion()
	for k: int in sources:
		if not calm:
			_fx.stream(_figs[k].home, f.home, Ui.GOLD, 6, MERGE_SLIDE)
			if _figs[k].picture:
				_figs[k].gather = 1.0
				_figs[k].gather_to = f.home
	f.pop_delay = 0.0 if calm else MERGE_SLIDE
	f.pop = 1.0
	f.glow = 1.0
	f.glow_col = Ui.GOLD
	var p: Piece = run.slots[slot]
	if p != null and p.star >= 3:
		_clock.hit_stop(0.08)
		_clock.add_trauma(0.3)


func start_battle(b: Battle) -> void:
	_hop = 0.0
	_felled = 0
	_queue.clear()
	_fx.clear()
	for n: Dictionary in _numbers:
		n["t"] = 0.0
	super.start_battle(b)
	for f: Fig in _figs:
		f.dead = false
		f.fall = 0.0
		f.pending = false
		f.swing.stop()


func end_battle() -> void:
	super.end_battle()
	_queue.clear()
	_fx.clear()
	for n: Dictionary in _numbers:
		n["t"] = 0.0
	for f: Fig in _figs:
		f.dead = false
		f.fall = 0.0
		f.swing.stop()
		f.flash = 0.0
		f.recoil = 0.0
		f.pending = false


## A banner was raised or joins the battle: the cloth pulses and the units it helps glow.
func rally(roles: PackedInt32Array, colour: Color) -> void:
	_pulse = 1.0
	for i: int in run.slots.size():
		var p: Piece = run.slots[i]
		if p == null or not roles.has(p.def.role) or (battle != null and not run.is_field(i)):
			continue
		var f: Fig = _figs[i]
		f.glow = 1.0
		f.glow_col = colour
		if not Ui.reduce_motion():
			_fx.ring(f.home, colour, 0.55, 0.5)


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
	if Ui.reduce_motion():
		_show_calm(events)
		return
	var struck: Dictionary = {}
	for e: Dictionary in events:
		var a: Battle.Fighter = e["from"]
		var b: Battle.Fighter = e["to"]
		var fa: Fig = _fig_of(a)
		var fb: Fig = _fig_of(b)
		var role: int = a.def.role
		var heal: bool = bool(e["heal"])
		var lands: float = UnitFight.lands_after(role)
		if not struck.has(a):
			struck[a] = true
			_strike(fa, fb, role, heal)
		elif role == UnitDef.Role.PIERCE:
			lands += UnitFight.PIERCE_DELAY
		var amount: int = int(round(float(e["amount"])))
		if heal:
			_later(lands, _healed.bind(fb, amount))
			continue
		var dead_now: bool = not b.alive and not fb.dead
		if dead_now:
			fb.dead = true
			fb.pending = true
		_later(lands, _impact.bind(fb, amount, dead_now, b.side, role, (fb.home - fa.home).normalized()))
	_read_timers()


## Reduce motion: the colours, numbers and falls, all at once and in place.
func _show_calm(events: Array[Dictionary]) -> void:
	for e: Dictionary in events:
		var b: Battle.Fighter = e["to"]
		var fb: Fig = _fig_of(b)
		var amount: int = int(round(float(e["amount"])))
		if bool(e["heal"]):
			_healed(fb, amount)
			continue
		var dead_now: bool = not b.alive and not fb.dead
		if dead_now:
			fb.dead = true
		_impact(fb, amount, dead_now, b.side, (e["from"] as Battle.Fighter).def.role, Vector3.ZERO)


## Looks at how soon each fighter strikes next, so the wind-up ends just as the blow falls.
func _read_timers() -> void:
	if battle == null:
		return
	for fi: Battle.Fighter in battle.fighters:
		var f: Fig = _fig_of(fi)
		var s: UnitFight.Swing = f.swing
		s.wind_to = 0.0
		var wind: float = UnitFight.beat(fi.def.role, "wind")
		if not fi.alive or fi.timer >= wind or battle.result != Battle.Result.RUNNING:
			continue
		var to: Battle.Fighter = battle.pick_heal(fi) if fi.def.role == UnitDef.Role.HEALER else null
		if to == null:
			to = battle.pick_target(fi)
		if to == null:
			continue
		s.wind_to = clampf(1.0 - (fi.timer - run.war.step * 2.0) / wind, 0.0, 1.0)
		if s.after < 0.0:
			_aim(f, _fig_of(to))


func _aim(fa: Fig, fb: Fig) -> void:
	fa.swing.way = fb.home - fa.home
	if fa != fb:
		fa.swing.dir = fa.swing.way.normalized()


## Runs call after some seconds of the fight, faster when the battle runs faster.
func _later(seconds: float, call: Callable) -> void:
	_queue.append({"t": seconds, "call": call})


func _run_queue(delta: float) -> void:
	var due: Array[Dictionary] = []
	for i: int in range(_queue.size() - 1, -1, -1):
		_queue[i]["t"] = float(_queue[i]["t"]) - delta
		if float(_queue[i]["t"]) <= 0.0:
			due.push_front(_queue[i])
			_queue.remove_at(i)
	for e: Dictionary in due:
		(e["call"] as Callable).call()


func _rate() -> float:
	return maxf(pace / 1.5, 1.0)


## Middle of the body, where hits land.
func _chest(f: Fig) -> Vector3:
	return f.home + Vector3(0, PLINTH_TOP + 0.42 * _picture_side(f.star), 0) if f.picture else f.home + Vector3(0, f.height * 0.5, 0)


## Where the weapon strikes or shoots from right now.
func _tip(f: Fig, at: Vector2 = Vector2(-1, -1)) -> Vector3:
	if not f.picture:
		return _chest(f)
	return f.node.transform * UnitLife.on_weapon(f.unit, f.pose, at if at.x >= 0.0 else UnitLife.tip(f.unit)) - _camera.basis.z * _look.picture_push


## The blow falls: the body strikes and the weapon's own effects are set up.
func _strike(fa: Fig, fb: Fig, role: int, heal: bool) -> void:
	_aim(fa, fb)
	fa.swing.after = 0.0
	fa.swing.wind = maxf(fa.swing.wind, 0.6)
	var strike: float = UnitFight.beat(role, "strike")
	match role:
		UnitDef.Role.TANK:
			_later(strike, _bash_lands.bind(fa, fb))
		UnitDef.Role.PIERCE:
			_later(strike * 0.6, _thrust.bind(fa, fb))
		UnitDef.Role.RANGED:
			_loose(fa, fb)
		UnitDef.Role.SPLASH:
			_later(strike, _throw_fire.bind(fa, fb))
			_later(UnitFight.lands_after(role), _explode.bind(fb))
		UnitDef.Role.HEALER:
			_later(strike, _send_light.bind(fa, fb, heal))
		UnitDef.Role.ASSASSIN:
			_vanish(fa)
			_later(strike, _cut_twice.bind(fa, fb))


## Shield bash: a wave of air, sparks and dust, and the target staggers.
func _bash_lands(fa: Fig, fb: Fig) -> void:
	var at: Vector3 = fa.home + fa.swing.dir * (UnitFight.step_in(fa.swing.way, _look.bash_reach) + 0.65) + Vector3(0, 0.38, 0)
	var way: float = _screen_angle(fa.swing.dir)
	_fx.glow(at, 0.26, Color(STEEL_LIGHT, 0.9), 0.14)
	_fx.cut(at - fa.swing.dir * 0.3, way, 0.5, Color(STEEL_LIGHT, 0.85), 0.2, 0.0)
	_fx.shards(at, fa.swing.dir, SPARK, 6, 0.5)
	_fx.burst(fb.home + Vector3(0, 0.05, 0), DUST, 5, 0.6, 0.25, 0.4, 0.05, 0.3)
	fb.recoil_power = 1.7
	_clock.add_trauma(0.06)
	Sfx.play("bash", randf_range(0.92, 1.08))


## Spear thrust: one long line through the target and out behind it.
func _thrust(fa: Fig, fb: Fig) -> void:
	var from: Vector3 = _chest(fa) + fa.swing.dir * (UnitFight.step_in(fa.swing.way, _look.lunge_reach) - 0.1)
	var to: Vector3 = _chest(fb) + fa.swing.dir * 0.75
	_fx.streak(from, to, 0.15, Color(SPARK, 0.9), 0.2)
	_fx.streak(from, to, 0.06, Color.WHITE, 0.16)
	_later(UnitFight.beat(UnitDef.Role.PIERCE, "strike") * 0.4, _fx.shards.bind(_chest(fb), fa.swing.dir, Color.WHITE, 4, 0.4))
	Sfx.play("thrust", randf_range(0.95, 1.1))


## Bow shot: the string snaps back and the arrow stays in the target for a moment.
func _loose(fa: Fig, fb: Fig) -> void:
	var flight: float = UnitFight.beat(UnitDef.Role.RANGED, "flight")
	var from: Vector3 = _tip(fa)
	var to: Vector3 = _chest(fb)
	_fx.arrow(from, to, flight / _rate())
	_fx.glow(from, 0.13, Color(1, 1, 1, 0.7), 0.1)
	_later(UnitFight.lands_after(UnitDef.Role.RANGED), _arrow_lands.bind(fb, (to - from).normalized()))
	Sfx.play("bow", randf_range(0.95, 1.08))


func _arrow_lands(fb: Fig, dir: Vector3) -> void:
	var at: Vector3 = _chest(fb)
	if not fb.dead:
		_fx.stick(at - dir * 0.06, dir, 0.4 / _rate())
	_fx.shards(at, -dir, Color(DUST, 0.95), 3, 0.28)


func _throw_fire(fa: Fig, fb: Fig) -> void:
	var from: Vector3 = _tip(fa)
	_fx.glow(from, 0.3, Color(FIRE_CORE, 0.9), 0.14)
	_fx.ball(from, _chest(fb), UnitFight.beat(UnitDef.Role.SPLASH, "flight") / _rate(), 0.13, FIRE, FIRE_CORE)
	Sfx.play("cast", randf_range(0.92, 1.05))


## Fireball: a short white flash, a ball of fire, then embers and smoke that linger.
func _explode(fb: Fig) -> void:
	var at: Vector3 = _chest(fb)
	_fx.glow(at, 0.7, Color(FIRE, 0.85), 0.3)
	_fx.glow(at, 0.42, FIRE_CORE, 0.2)
	_fx.glow(at, 0.24, Color.WHITE, 0.1)
	_fx.ring(fb.home, Color(FIRE_CORE, 0.6), 0.72, 0.26)
	_fx.shards(at, Vector3.UP, FIRE_CORE, 5, 0.55)
	_fx.burst(at, FIRE, 8, 0.9, 0.9, 0.55, 0.045, 0.6)
	_later(0.1, _fx.smoke.bind(at + Vector3(0, 0.15, 0), Color(0.2, 0.17, 0.2, 0.4), 3, 0.2))
	_clock.add_trauma(0.08)
	Sfx.play("blast", randf_range(0.9, 1.05))


func _send_light(fa: Fig, fb: Fig, heal: bool) -> void:
	var from: Vector3 = _tip(fa)
	var col: Color = LEAF if heal else LEAF_DARK
	_fx.glow(from, 0.26, Color(col, 0.8), 0.18)
	_fx.ball(from, _chest(fb), UnitFight.beat(UnitDef.Role.HEALER, "flight") / _rate(), 0.09, col, Color("#f4ffe0"), 0.45 if heal else 0.15)
	if not heal:
		_later(UnitFight.beat(UnitDef.Role.HEALER, "flight"), _fx.shards.bind(_chest(fb), Vector3.UP, LEAF, 4, 0.35))


func _vanish(fa: Fig) -> void:
	_fx.smoke(fa.home + Vector3(0, 0.2, 0), Color(SHADOW, 0.6), 4, 0.24)
	Sfx.play("vanish", randf_range(0.95, 1.08))


## Two crossed cuts beside the target, then smoke where the shade comes back.
func _cut_twice(fa: Fig, fb: Fig) -> void:
	var at: Vector3 = _chest(fb)
	var stand: Vector3 = fb.home + UnitFight.beside(fa.swing.way) + Vector3(0, 0.2, 0)
	_fx.streak(fa.home + Vector3(0, 0.3, 0), stand, 0.16, Color(SHADOW, 0.55), 0.18)
	_fx.smoke(stand, Color(SHADOW, 0.5), 2, 0.2)
	_one_cut(at, 0.8)
	_later(UnitFight.SECOND_CUT, _one_cut.bind(at, PI - 0.8))
	_later(UnitFight.SECOND_CUT, _flinch.bind(fb))
	_later(UnitFight.beat(UnitDef.Role.ASSASSIN, "hold"), _fx.smoke.bind(fa.home + Vector3(0, 0.2, 0), Color(SHADOW, 0.4), 3, 0.2))


func _one_cut(at: Vector3, angle: float) -> void:
	var d: Vector3 = _camera.basis.x * cos(angle) + _camera.basis.y * sin(angle)
	_fx.cut(at - d * 0.22, angle, 0.52, Color(CUT, 0.95), 0.18, 1.3)
	_fx.cut(at - d * 0.18, angle, 0.42, Color.WHITE, 0.12, 1.3)
	_fx.shards(at, d, CUT, 2, 0.4)
	Sfx.play("cut", randf_range(0.95, 1.15))


func _flinch(fb: Fig) -> void:
	fb.recoil = 1.0
	fb.flash = maxf(fb.flash, 0.7)


func _screen_angle(dir: Vector3) -> float:
	return atan2(dir.dot(_camera.basis.y), dir.dot(_camera.basis.x))


func _healed(fb: Fig, amount: int) -> void:
	fb.flash = 0.7
	fb.flash_col = Ui.GOOD
	if not Ui.reduce_motion():
		_fx.rise(fb.home + Vector3(0, 0.1, 0), LEAF, 6)
		_fx.ring(fb.home, Color(LEAF, 0.9), 0.55, 0.4)
		_fx.glow(_chest(fb), 0.4, Color(LEAF, 0.45), 0.35)
	Sfx.play("heal", randf_range(0.95, 1.05))
	_number(fb, amount, true)


## A hit lands: flash, stagger, number and maybe a fall. dir points away from the attacker.
func _impact(fb: Fig, amount: int, dead_now: bool, side: int, role: int, dir: Vector3) -> void:
	fb.flash = 1.0
	fb.flash_col = Color.WHITE
	if not Ui.reduce_motion():
		fb.recoil = 1.0
		fb.recoil_dir = dir
		if role != UnitDef.Role.TANK:
			fb.recoil_power = 1.0
		if fb.picture and fb.role == UnitDef.Role.TANK:
			# Takes it on the shield.
			fb.guard = 1.0
			_fx.shards(_tip(fb), -dir, SPARK, 3, 0.32)
	Sfx.play("hit", randf_range(0.92, 1.08))
	_number(fb, amount, false)
	if dead_now:
		fb.pending = false
		fb.fall = 1.0
		fb.swing.stop()
		Sfx.play("fall", Sfx.chain_pitch(_felled) if side == 1 else 0.9)
		if side == 1:
			_felled += 1
		Sfx.haptic("thud" if side == 0 else "tick")
		_clock.hit_stop(0.06)
		_clock.add_trauma(0.25)
		if not Ui.reduce_motion():
			_fx.burst(fb.home + Vector3(0, 0.08, 0), Color("#c9c4d6"), 6, 0.5, 0.3, 0.5, 0.05, 0.3)


## Things in the hand while a fighter winds up: the drawn arrow, the growing orb.
func _hold_weapon(f: Fig) -> void:
	var w: float = f.swing.wind
	if f.swing.after >= 0.0 or w < 0.12 or not f.picture:
		return
	match f.role:
		UnitDef.Role.RANGED:
			var hand: Vector3 = _tip(f)
			var pull: float = 0.04 + 0.2 * w
			var nock: Vector3 = hand - f.swing.dir * pull
			for end: Vector2 in [Vector2(0.255, 0.285), Vector2(0.345, 0.825)]:
				_fx.hold_streak(nock, _tip(f, end), 0.02, Color(1, 1, 1, 0.9))
			_fx.hold_arrow(nock + f.swing.dir * 0.17, f.swing.dir)
		UnitDef.Role.SPLASH:
			var at: Vector3 = _tip(f)
			_fx.hold_glow(at, 0.1 + 0.2 * w + 0.02 * sin(_time * 40.0), Color(FIRE, 0.55 * w))
			_fx.hold_glow(at, 0.06 + 0.09 * w, Color(FIRE_CORE, 0.9 * w))
		UnitDef.Role.HEALER:
			_fx.hold_glow(_tip(f), 0.1 + 0.16 * w, Color(LEAF, 0.6 * w))
		UnitDef.Role.ASSASSIN:
			_fx.hold_glow(f.home + Vector3(0, 0.12, 0), 0.32 * w, Color(SHADOW, 0.35 * w))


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
	# Over a picture's own chest; any higher and it would seem to hit the row behind.
	var rise: float = fb.height * 0.32 if fb.picture else fb.height + 0.25
	slot["at"] = fb.home + Vector3(randf_range(-0.22, 0.22), rise + randf_range(0.0, 0.15), 0)
	slot["text"] = ("+%d" % amount) if heal else str(amount)
	slot["heal"] = heal


func _fig_of(f: Battle.Fighter) -> Fig:
	var index: int = f.row * run.war.cols + f.col
	return _figs[index + (ENEMY_BASE if f.side == 1 else 0)]


func is_busy() -> bool:
	for f: Fig in _figs:
		if f.drop > 0.0 or f.pop > 0.0 or f.back > 0.0 or f.hop > 0.0 or f.gather > 0.0:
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
	_acts = move_toward(_acts, 0.0 if battle != null else 1.0, d / 0.25)
	_follow_drag(delta)
	_run_queue(d * _rate())
	var shadow_mm: MultiMesh = _shadows.multimesh
	var ns: int = 0
	for pl: MultiMeshInstance3D in _plinths:
		pl.multimesh.visible_instance_count = 0
	for i: int in _figs.size():
		var f: Fig = _figs[i]
		_tick_fig(f, d)
		var visible_now: bool = f.shown and not (f.dead and f.fall <= 0.0 and not f.pending)
		f.node.visible = visible_now or f.gather > 0.0
		if not visible_now:
			if f.gather > 0.0:
				_show_gather(f)
			continue
		var pos: Vector3 = f.home
		var sc: Vector3 = Vector3.ONE
		var basis: Basis = Basis()
		# Turn of a picture in its own plane, and how solid it is.
		var tilt: float = 0.0
		var solid: float = 1.0
		var pose: UnitLife.Pose = f.pose
		UnitLife.stand(pose, _time, i, _look, 0.0 if calm else _idle, _acts)
		if f.greet > 0.0 and not calm:
			pose.act = UnitLife.act_curve(1.0 - f.greet)
		if i == _drag_slot:
			pos = to_world(_drag_pos - Vector2(0, LIFT), DRAG_HEIGHT)
			sc = Vector3(1.08, 1.08, 1.08)
			if not calm:
				# Hangs from the finger and swings behind it.
				tilt = _swing
				pose.act = 0.0
				pose.head.z += _swing * 0.6
		elif i == _press_slot and _drag_slot < 0 and battle == null:
			pos.y += 0.06
			sc = Vector3(1.04, 0.94, 1.04)
		if f.back > 0.0:
			pos = f.home.lerp(f.back_from, f.back * f.back)
		if f.hop > 0.0:
			var t: float = 1.0 - f.hop
			pos = f.hop_from.lerp(f.home, smoothstep(0.0, 1.0, t))
			pos.y += 4.0 * t * (1.0 - t) * _look.hop_height
			tilt = -signf(f.home.x - f.hop_from.x) * 0.14 * sin(t * PI)
		if f.drop > 0.0:
			var t: float = 1.0 - f.drop
			pos.y += (1.0 - _ease_out_bounce(t)) * 0.6 if not calm else 0.0
		if f.pop > 0.0 and f.pop_delay <= 0.0 and not calm:
			sc = merge_scale(1.0 - f.pop, _look.merge_squash)
			# The merged unit jumps for joy with its weapon up.
			pos.y += sin((1.0 - f.pop) * PI) * _look.merge_hop
			pose.act = sin(minf((1.0 - f.pop) * 1.4, 1.0) * PI)
		if f.flash > 0.0 and not calm and not f.swing.active() and not f.dead:
			var k: float = f.flash * _look.hit_squash
			sc = Vector3(1.0 + k, 1.0 - k, 1.0 + k)
		if f.swing.active() and not calm:
			UnitFight.apply(f.swing, f.role, pose, _look)
			pos += f.swing.pos
			sc *= f.swing.scale
			tilt += f.swing.tilt
			solid *= f.swing.solid
		f.moved = Vector3.ZERO if f.swing.away or not f.swing.active() or calm else f.swing.pos
		if f.recoil > 0.0 and not calm:
			var k: float = f.recoil * f.recoil
			pos += f.recoil_dir * _look.recoil_reach * f.recoil_power * k
			pose.head.z += _look.recoil_turn * k * (1.0 if i % 2 == 0 else -1.0)
			pose.head.y -= 0.02 * k
			pose.lean += f.recoil_dir.x * 0.08 * k
			pose.blink = maxf(pose.blink, minf(f.recoil * 3.0, 1.0))
		if _hop > 0.0 and i < ENEMY_BASE and not f.dead and battle != null:
			var h: float = absf(sin(_hop * PI * 2.0))
			pos.y += h * 0.12
			sc = Vector3(1.0 - 0.05 * h, 1.0 + 0.08 * h, 1.0 - 0.05 * h)
			pose.act = h
		if _idle > 0.0 and not calm and f.drop <= 0.0 and f.pop <= 0.0 and not f.dead:
			sc.y *= 1.0 + _look.idle_amount * _idle * sin(_time * 2.2 + float(i) * 1.7)
		if f.dead:
			var k: float = 1.0 - f.fall
			pose.blink = 0.0 if f.pending else 1.0
			if f.picture:
				# A flat picture tips over sideways; tipped back it would look paper-thin.
				tilt = (0.0 if calm else k * _look.fall_tilt) * (1.0 if i % 2 == 0 else -1.0)
				solid = 1.0 - smoothstep(0.35, 1.0, k)
			elif not calm:
				basis = Basis(Vector3.RIGHT if i >= ENEMY_BASE else Vector3.LEFT, k * PI * 0.45)
				pos.y -= k * 0.05
			# A figure can't fade in this renderer, so it shrinks away at the end of the fall.
			sc *= maxf(1.0 - smoothstep(0.55, 1.0, k), 0.01)
		if f.guard > 0.0 and not calm and not f.dead:
			pose.act = maxf(pose.act, 1.4 * sin(f.guard * PI * 0.5))
		if i == selected and battle == null:
			pos.y += 0.06
		if f.picture:
			if pose.act != 0.0:
				pose.lean += UnitLife.part(f.unit, "lean") * pose.act
				pose.head.y -= UnitLife.part(f.unit, "nod") * pose.act
				sc.y *= 1.0 + UnitLife.part(f.unit, "hop") * pose.act
			f.node.transform = _picture_at(f, pos, sc, tilt)
			_show_pose(f)
			if battle != null and not f.dead and not calm:
				_hold_weapon(f)
			_set_solid(f, solid)
			_add_plinth(f, i >= ENEMY_BASE, f.home if f.swing.away else pos, f.fall if f.dead else 1.0)
		else:
			f.node.transform = Transform3D(basis.scaled(sc), pos)
		_show_glow(f)
		if ns < shadow_mm.instance_count:
			var lift: float = maxf(pos.y, 0.0)
			var s: float = 0.78 * (1.0 - clampf(lift, 0.0, 0.6))
			var ground: Vector3 = Vector3(pos.x, 0.004, pos.z)
			shadow_mm.set_instance_transform(ns, Transform3D(Basis().scaled(Vector3(s, 1, s * 0.9)), ground))
			shadow_mm.set_instance_color(ns, Color(1, 1, 1, (1.0 - clampf(lift, 0.0, 0.6)) * (f.fall if f.dead else 1.0)))
			ns += 1
		if f.picture and ns < shadow_mm.instance_count:
			var fs: float = _look.picture_shadow * _picture_side(f.star)
			var under: Vector3 = Vector3(pos.x, pos.y + PLINTH_TOP + 0.004, pos.z + PICTURE_FORWARD)
			shadow_mm.set_instance_transform(ns, Transform3D(Basis().scaled(Vector3(fs, 1, fs * 0.7)), under))
			shadow_mm.set_instance_color(ns, Color(1, 1, 1, 0.8 * solid))
			ns += 1
	shadow_mm.visible_instance_count = ns
	_hop = maxf(0.0, _hop - d / 0.8)
	_cheer = maxf(0.0, _cheer - d / 1.2)
	for key: String in ["banner", "enemy_banner"]:
		(_mats[key] as ShaderMaterial).set_shader_parameter("amp", _banner_amp * (1.0 + 2.0 * maxf(_cheer, _pulse)) if not calm else 0.0)
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - d / _look.rally_time)
		(_mats["banner"] as ShaderMaterial).set_shader_parameter("pulse", _pulse)
	_fx.update(d)
	for n: Dictionary in _numbers:
		if float(n["t"]) > 0.0:
			n["t"] = float(n["t"]) - d / 0.7
			if not calm:
				n["at"] = (n["at"] as Vector3) + Vector3(0, 0.35 * d, 0)
	_update_marks()
	_update_banners(d)
	_overlay.queue_redraw()


## Upright towards the camera with the feet on the plinth, moved closer so nothing cuts them off.
func _picture_at(f: Fig, pos: Vector3, sc: Vector3, tilt: float) -> Transform3D:
	var look: Basis = _camera.basis.orthonormalized()
	var side: float = _picture_side(f.star)
	var at: Vector3 = pos + Vector3(0, PLINTH_TOP, PICTURE_FORWARD) + look.z * _look.picture_push
	return Transform3D(look * Basis(Vector3.BACK, tilt) * Basis.from_scale(sc * side), at)


## Sends the pose to the shader, only when it changed.
func _show_pose(f: Fig) -> void:
	var body: Color = f.pose.body()
	var head: Color = f.pose.head_color()
	if body != f.shown_body:
		f.shown_body = body
		f.mat.set_shader_parameter("pose", body)
	if head != f.shown_head:
		f.shown_head = head
		f.mat.set_shader_parameter("head", head)


## A dragged unit swings behind the finger, and a picked one answers with its act.
func _follow_drag(delta: float) -> void:
	var speed: float = 0.0
	if _drag_slot >= 0:
		if not is_nan(_drag_x):
			speed = (_drag_pos.x - _drag_x) / maxf(delta, 0.001) / cell()
		_drag_x = _drag_pos.x
	else:
		_drag_x = NAN
	_swing = lerpf(_swing, clampf(speed * 0.06, -1.0, 1.0) * _look.drag_swing, 1.0 - exp(-delta * 12.0))
	if selected != _greeted:
		_greeted = selected
		if selected >= 0 and selected < _figs.size() and battle == null:
			_figs[selected].greet = 1.0


func _add_plinth(f: Fig, enemy: bool, pos: Vector3, amount: float) -> void:
	var mm: MultiMesh = _plinths[clampi(f.star, 1, 3) - 1 + (3 if enemy else 0)].multimesh
	var n: int = mm.visible_instance_count
	if n >= mm.instance_count or amount <= 0.0:
		return
	mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * amount), pos))
	mm.set_instance_color(n, Color.WHITE)
	mm.visible_instance_count = n + 1


## A merged unit slides into the one that stays.
func _show_gather(f: Fig) -> void:
	var t: float = 1.0 - f.gather
	var pos: Vector3 = f.home.lerp(f.gather_to, t * t)
	pos.y += 0.12 * sin(t * PI)
	f.node.transform = _picture_at(f, pos, Vector3.ONE * (1.0 - 0.35 * t), 0.0)
	_set_solid(f, 1.0 - 0.5 * t * t)


func _set_solid(f: Fig, solid: float) -> void:
	if solid != f.solid:
		f.solid = solid
		f.mat.set_shader_parameter("solid", solid)


func _tick_fig(f: Fig, delta: float) -> void:
	var was_dropping: bool = f.drop > 0.0
	f.drop = maxf(0.0, f.drop - delta / 0.32)
	if was_dropping and f.drop <= 0.0 and f.dust:
		f.dust = false
		if not Ui.reduce_motion():
			_fx.burst(f.home + Vector3(0, 0.03, 0), Color("#d8ccb4"), 6, 0.6, 0.2, 0.35, 0.035, 0.2)
	var was_hopping: bool = f.hop > 0.0
	f.hop = maxf(0.0, f.hop - delta / _look.hop_time)
	f.gather = maxf(0.0, f.gather - delta / MERGE_SLIDE)
	if was_hopping and f.hop <= 0.0:
		f.drop = 0.0
		f.dust = false
		_fx.burst(f.home + Vector3(0, 0.03, 0), Color("#d8ccb4"), 6, 0.6, 0.2, 0.35, 0.035, 0.2)
	if f.pop_delay > 0.0:
		f.pop_delay -= delta
		if f.pop_delay <= 0.0 and not Ui.reduce_motion():
			_fx.ring(f.home, Ui.GOLD, 0.6)
			_fx.burst(f.home + Vector3(0, 0.2, 0), Ui.GOLD, 10, 1.0, 0.9, 0.5)
	else:
		f.pop = maxf(0.0, f.pop - delta / _look.merge_time)
		f.glow = maxf(0.0, f.glow - delta / _look.rally_time)
	f.back = maxf(0.0, f.back - delta / Ui.BASE)
	f.guard = maxf(0.0, f.guard - delta / 0.3)
	UnitFight.advance(f.swing, f.role, delta * _rate())
	f.recoil = maxf(0.0, f.recoil - delta / _look.recoil_time)
	f.greet = maxf(0.0, f.greet - delta / UnitLife.ACT_TIME)
	f.flash = maxf(0.0, f.flash - delta / (Ui.FAST * 1.5))
	if f.dead and f.fall > 0.0:
		f.fall = maxf(0.0, f.fall - delta / Ui.SLOW)


## Squash and stretch of a merge over t from 0 to 1: flat and wide, tall and thin, then settled.
static func merge_scale(t: float, amount: float) -> Vector3:
	var k: float = sin(t * TAU * 1.25) * pow(1.0 - t, 1.4) * amount
	var punch: float = 1.0 + 0.12 * sin(minf(t * 1.6, 1.0) * PI)
	return Vector3((1.0 + k * 0.7) * punch, (1.0 - k) * punch, (1.0 + k * 0.7) * punch)


## Sends a figure's hit flash or glow to the clay shader, only when it changed.
func _show_glow(f: Fig) -> void:
	var c: Color = Color(0, 0, 0, 0)
	if f.flash > 0.0:
		c = Color(f.flash_col, f.flash * _look.hit_flash)
	elif f.glow > 0.0 and f.pop_delay <= 0.0:
		c = Color(f.glow_col, f.glow * _look.merge_glow)
	if c != f.shown_glow:
		f.shown_glow = c
		f.mat.set_shader_parameter("glow", c)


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
		elif editing and merge_slots.has(i):
			col = Color(Ui.GOLD, 0.8 if Ui.reduce_motion() else 0.6 + 0.35 * sin(_time * 5.0))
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
			# A fallen banner lies on the table beside the board, smaller, so it stays in view.
			var small: float = 1.0 - 0.45 * k
			bn.transform = Transform3D(Basis(Vector3.BACK, -tip).scaled(Vector3(small, small, small)), home + Vector3(0, lift - 0.4 * k, 0))
		else:
			bn.position = home


# Overlay ----------------------------------------------------------------------------------

func _draw_overlay() -> void:
	var font: Font = get_theme_default_font()
	var w: WarDef = run.war
	var small: int = Ui.fs(Ui.FONT_CAPTION)
	var enemy_top: Rect2 = enemy_rect(w.cols * (w.rows - 1))
	var bench0: Rect2 = slot_rect(run.field_size())
	_draw_raised(_overlay)
	# Labels help while placing; a battle only needs the figures and their health.
	if battle == null:
		_text(font, Vector2(0, enemy_top.position.y - _cell * 0.16), Strings.ENEMY_ZONE % run.round, size.x, small, Ui.ENEMY.lightened(0.25))
		_text(font, Vector2(0, bench0.position.y - _cell * 0.16), Strings.BENCH, size.x, small, Ui.TEXT)
	for row: int in w.rows if battle == null else 0:
		var name: String = Strings.FRONT if row == 0 else Strings.BACK_ROW
		var own: Rect2 = slot_rect(row * w.cols)
		var their: Rect2 = enemy_rect(row * w.cols)
		var gx: float = own.position.x - GUTTER
		var gs: int = UnitCard.fit(font, name, GUTTER - 14, small - 4)
		_overlay.draw_string(font, Vector2(gx, own.get_center().y + small * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, GUTTER - 14, gs, Ui.MUTED)
		_overlay.draw_string(font, Vector2(gx, their.get_center().y + small * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, GUTTER - 14, gs, Ui.MUTED)
	if battle != null:
		for fi: Battle.Fighter in battle.fighters:
			if not fi.alive:
				continue
			var fg: Fig = _fig_of(fi)
			var top: Vector2 = to_screen(fg.home + Vector3(0, fg.height + 0.08, 0))
			if fg.picture:
				top = to_screen(fg.home + fg.moved) + Vector2(0, 16.0 - _cell * BAR_RISE)
			var bar: Rect2 = Rect2(top + Vector2(-_cell * 0.34, -16), Vector2(_cell * 0.68, 14))
			_overlay.draw_style_box(_bar_back, bar.grow(4))
			var full: float = clampf(fi.hp / fi.max_hp, 0.0, 1.0)
			if full > 0.0:
				_overlay.draw_style_box(_bar_own if fi.side == 0 else _bar_enemy, Rect2(bar.position, Vector2(maxf(bar.size.x * full, 8.0), bar.size.y)))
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
