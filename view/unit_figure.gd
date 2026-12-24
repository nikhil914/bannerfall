class_name UnitFigure
extends RefCounted
## Clay figure meshes for the 3D field. Each role keeps its 1.1.0 sign as a prop: a big shield,
## a bow, a glowing orb, a staff with a leaf, a hood, a long pike. Yours stand on blue bases,
## enemies on red, and every star adds a gold stud and a little height.
## One surface of vertex-coloured clay per figure, so a figure is one draw.

const SKIN: Color = Color("#f2c49b")
const WOOD: Color = Color("#a8703c")
const STEEL: Color = Color("#c3cddd")
const INK: Color = Color("#1b1d27")
const STUD: Color = Color("#ffcc4d")
const BASE_R: float = 0.36
const HEX_R: float = 0.39
const HEAD_R: float = 0.135
## Yours turn a little to the side, so shield, bow and staff show past their backs.
const ALLY_TURN: float = -0.55
## Tallest point of a star 1 figure, in cells.
const HEIGHT: float = 0.72


static func mesh(def: UnitDef, star: int, enemy: bool, style: Dictionary) -> ArrayMesh:
	var key: String = "fig:%s:%d:%d:%s" % [def.id, star, int(enemy), str(style.get("key", ""))]
	return MeshKit.cached(key, func() -> ArrayMesh: return build(def, star, enemy, style))


static func height(star: int) -> float:
	return HEIGHT * scale_for(star)


static func scale_for(star: int) -> float:
	return 1.0 + 0.1 * float(clampi(star, 1, 3) - 1)


static func build(def: UnitDef, star: int, enemy: bool, style: Dictionary) -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var paint: float = float(style.get("paint", 0.0))
	var body_col: Color = Looks.paint(def.colour, paint)
	var dark: Color = body_col.darkened(0.3)
	var s: float = scale_for(star)
	# Facing: yours look up the field (-z), enemies look down at you (+z).
	var face: Transform3D = Transform3D(Basis(Vector3.UP, PI) if enemy else Basis(Vector3.UP, ALLY_TURN), Vector3.ZERO)
	var body_s: float = s * 1.2
	var root: Transform3D = face * Transform3D(Basis().scaled(Vector3(body_s, body_s, body_s)), Vector3.ZERO)
	_plinth(b, star, enemy, style)
	var feet: float = 0.07 / 1.2
	var floor_at: Transform3D = root * Transform3D(Basis(), Vector3(0, feet, 0))
	var head_y: float = 0.42
	match def.role:
		UnitDef.Role.TANK:
			MeshKit.pill(b, floor_at, 0.155, 0.33, body_col, 14, 3)
			_head(b, root, head_y, 0.165)
			_helm(b, root, head_y, STEEL)
			MeshKit.rounded_box(b, root * Transform3D(Basis(), Vector3(0, head_y + 0.11, 0.0)), Vector3(0.05, 0.07, 0.2), 0.022, body_col, 1)
			var shield: Transform3D = root * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.17, 0.23, -0.13))
			MeshKit.rounded_box(b, shield, Vector3(0.34, 0.36, 0.07), 0.03, STEEL, 1)
			MeshKit.rounded_box(b, shield * Transform3D(Basis(), Vector3(0, 0, -0.012)), Vector3(0.27, 0.29, 0.07), 0.025, body_col.lightened(0.1), 1)
			MeshKit.sphere(b, shield * Transform3D(Basis(), Vector3(0, 0, -0.045)), 0.055, STUD, 8, 4)
		UnitDef.Role.RANGED:
			MeshKit.pill(b, floor_at, 0.13, 0.32, body_col, 14, 3)
			_belt(b, floor_at, 0.132)
			_head(b, root, head_y, 0.145)
			# Hood with a small peak, and a feather.
			_cap(b, root, head_y, dark)
			MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, head_y + 0.08, 0.04)), 0.105, 0.15, dark, 14)
			MeshKit.rod(b, root, Vector3(0.07, head_y + 0.09, 0.02), Vector3(0.12, head_y + 0.23, 0.08), 0.014, Color("#f2f2f6"))
			_bow(b, root * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.23, 0.29, -0.06)))
			# Quiver on the back.
			MeshKit.rod(b, root, Vector3(-0.06, 0.16, 0.13), Vector3(-0.13, 0.36, 0.16), 0.05, WOOD.darkened(0.15), 10)
			for k: int in 2:
				MeshKit.rod(b, root, Vector3(-0.12 - 0.03 * k, 0.33, 0.15), Vector3(-0.145 - 0.04 * k, 0.43, 0.17), 0.012, Color("#f2f2f6"), 5)
		UnitDef.Role.SPLASH:
			MeshKit.cone(b, floor_at, 0.2, 0.4, body_col, 18)
			MeshKit.pill(b, floor_at, 0.12, 0.31, body_col, 14, 3)
			_belt(b, floor_at, 0.15)
			_head(b, root, head_y, 0.15)
			MeshKit.chamfer_cylinder(b, root * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, head_y + 0.055, 0)), 0.2, 0.03, 0.012, dark, 20)
			MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, head_y + 0.07, 0)), 0.13, 0.2, dark, 16)
			MeshKit.rod(b, root, Vector3(0.23, 0.07, -0.02), Vector3(0.23, 0.44, -0.02), 0.024, WOOD, 8)
			b.shine = 0.35
			MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(0.23, 0.5, -0.02)), 0.08, Color("#ffb52e"), 12, 6)
			b.shine = 0.0
		UnitDef.Role.HEALER:
			var trim: Color = Color("#3fae74")
			MeshKit.cone(b, floor_at, 0.2, 0.42, body_col, 18)
			MeshKit.chamfer_cylinder(b, floor_at, 0.2, 0.035, 0.015, trim, 18)
			MeshKit.pill(b, floor_at, 0.125, 0.32, body_col, 14, 3)
			_head(b, root, head_y, 0.15)
			_cap(b, root, head_y, body_col)
			MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(0, head_y + 0.13, 0.0)), 0.04, trim, 8, 3)
			MeshKit.rod(b, root, Vector3(0.23, 0.07, -0.02), Vector3(0.23, 0.46, -0.02), 0.024, WOOD, 8)
			for side: float in [-1.0, 1.0]:
				var leaf: Transform3D = root * Transform3D(Basis(Vector3.FORWARD, side * 0.75) * Basis().scaled(Vector3(0.6, 1.15, 0.5)), Vector3(0.23 + side * 0.05, 0.53, -0.02))
				MeshKit.sphere(b, leaf, 0.075, Color("#57c97e"), 8, 4)
		UnitDef.Role.ASSASSIN:
			MeshKit.pill(b, floor_at, 0.125, 0.32, body_col, 14, 3)
			_belt(b, floor_at, 0.128)
			_head(b, root, head_y, 0.14)
			# Deep hood that leaves the face open, with a cloak behind.
			_cap(b, root, head_y, dark)
			MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, head_y + 0.05, 0.06)), 0.11, 0.17, dark, 14)
			MeshKit.rounded_box(b, root * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 0.2, 0.13)), Vector3(0.24, 0.27, 0.05), 0.024, dark, 1)
			for side: float in [-1.0, 1.0]:
				MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, -0.7) * Basis(Vector3.FORWARD, side * 0.35), Vector3(side * 0.19, 0.24, -0.08)), 0.036, 0.24, STEEL, 8)
		UnitDef.Role.PIERCE:
			MeshKit.pill(b, floor_at, 0.135, 0.32, body_col, 14, 3)
			_belt(b, floor_at, 0.137)
			_head(b, root, head_y, 0.15)
			_helm(b, root, head_y, STEEL)
			MeshKit.chamfer_cylinder(b, root * Transform3D(Basis(), Vector3(0, head_y + 0.02, 0)), 0.19, 0.025, 0.01, STEEL.darkened(0.08), 20)
			var foot: Vector3 = Vector3(0.21, 0.06, 0.08)
			var tip: Vector3 = Vector3(0.21, 0.56, -0.12)
			MeshKit.rod(b, root, foot, tip, 0.025, WOOD, 8)
			var dir: Vector3 = (tip - foot).normalized()
			var tb: Basis = Basis(Vector3.RIGHT, -atan2(-dir.z, dir.y))
			MeshKit.cone(b, root * Transform3D(tb, tip), 0.055, 0.15, STEEL, 10)
			MeshKit.sphere(b, root * Transform3D(Basis(), tip), 0.038, body_col, 8, 4)
	if star >= 3:
		MeshKit.chamfer_cylinder(b, root * Transform3D(Basis(), Vector3(0, 0.27, 0)), 0.165, 0.035, 0.014, STUD, 18)
	return b.commit()


## Base of a unit without the figure, for units drawn as a picture.
static func plinth(star: int, enemy: bool, style: Dictionary) -> ArrayMesh:
	var key: String = "plinth:%d:%d:%s" % [star, int(enemy), str(style.get("key", ""))]
	return MeshKit.cached(key, func() -> ArrayMesh:
		var b: MeshKit.Builder = MeshKit.Builder.new()
		_plinth(b, star, enemy, style)
		return b.commit())


## Yours are round and enemies six-sided, so the sides differ by shape as well as colour.
static func _plinth(b: MeshKit.Builder, star: int, enemy: bool, style: Dictionary) -> void:
	var team: Color = style.get("enemy", Ui.ENEMY) if enemy else style.get("ally", Ui.ALLY)
	var rim: Color = style.get("rim", INK)
	var sides: int = 6 if enemy else 24
	var r: float = HEX_R if enemy else BASE_R
	MeshKit.chamfer_cylinder(b, Transform3D.IDENTITY, r, 0.05, 0.015, rim, sides)
	MeshKit.chamfer_cylinder(b, Transform3D(Basis(), Vector3(0, 0.02, 0)), r - 0.035, 0.07, 0.025, team.darkened(0.15), sides, team)
	var pattern: String = str(style.get("base_pattern", ""))
	if star >= 3:
		MeshKit.ring(b, Transform3D(Basis(), Vector3(0, 0.0915, 0)), r - 0.095, r - 0.062, STUD, sides)
	if pattern == "ring":
		MeshKit.ring(b, Transform3D(Basis(), Vector3(0, 0.092, 0)), r * 0.62, r * 0.74, rim.lerp(team, 0.35), sides)
	elif pattern == "gold":
		MeshKit.ring(b, Transform3D(Basis(), Vector3(0, 0.092, 0)), r * 0.8, r - 0.04, STUD, sides)
	# Studs face the camera on both sides.
	for i: int in star:
		var x: float = (float(i) - float(star - 1) * 0.5) * 0.115
		MeshKit.sphere(b, Transform3D(Basis(), Vector3(x, 0.08, 0.27)), 0.046, STUD, 8, 4)


## Head, face and hands. reach is how far the hands sit from the middle.
static func _head(b: MeshKit.Builder, root: Transform3D, y: float, reach: float) -> void:
	MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(0, y, 0)), HEAD_R, SKIN, 12, 6)
	for sx: float in [-1.0, 1.0]:
		MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(sx * 0.052, y - 0.005, -0.122)), 0.024, INK, 6, 3)
		MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(sx * (reach + 0.035), 0.24, -0.05)), 0.048, SKIN, 7, 4)


## Close cap over the top and back of the head.
static func _cap(b: MeshKit.Builder, root: Transform3D, y: float, col: Color) -> void:
	MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(0, y + 0.028, 0.032)), HEAD_R + 0.014, col, 12, 6)


static func _helm(b: MeshKit.Builder, root: Transform3D, y: float, col: Color) -> void:
	MeshKit.sphere(b, root * Transform3D(Basis().scaled(Vector3(1.0, 0.8, 1.0)), Vector3(0, y + 0.045, 0.012)), HEAD_R + 0.016, col, 12, 6)


static func _belt(b: MeshKit.Builder, floor_at: Transform3D, radius: float) -> void:
	MeshKit.chamfer_cylinder(b, floor_at * Transform3D(Basis(), Vector3(0, 0.11, 0)), radius + 0.008, 0.04, 0.012, WOOD.darkened(0.35), 14)


static func _bow(b: MeshKit.Builder, at: Transform3D) -> void:
	var pts: Array[Vector3] = []
	for k: int in 7:
		var a: float = lerpf(-1.15, 1.15, float(k) / 6.0)
		pts.append(Vector3(0, sin(a) * 0.23, -cos(a) * 0.13))
	for k: int in pts.size() - 1:
		MeshKit.rod(b, at, pts[k], pts[k + 1], 0.024, WOOD, 6)
	MeshKit.rod(b, at, pts[0], pts[pts.size() - 1], 0.007, Color("#f2f2f6"), 4)
