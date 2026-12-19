class_name UnitFigure
extends RefCounted
## Clay figure meshes for the 3D field. Each role keeps its 1.1.0 sign as a prop: a big shield,
## a bow, a glowing orb, a staff with a leaf, a hood, a long pike. Yours stand on blue bases,
## enemies on red, and every star adds a gold stud and a little height.
## Surface 0 is clay (vertex colour), surface 1 glows.

const SKIN: Color = Color("#e9c7a3")
const WOOD: Color = Color("#9a6a3e")
const STEEL: Color = Color("#c9d1de")
const INK: Color = Color("#1b1d27")
const STUD: Color = Color("#ffcc4d")
const BASE_R: float = 0.34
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
	b.use_surface(1)
	b.use_surface(0)
	var team: Color = style.get("enemy", Ui.ENEMY) if enemy else style.get("ally", Ui.ALLY)
	var rim: Color = style.get("rim", INK)
	var paint: float = float(style.get("paint", 0.0))
	var body_col: Color = Looks.paint(def.colour, paint)
	var s: float = scale_for(star)
	# Facing: yours look up the field (-z), enemies look down at you (+z).
	var face: Transform3D = Transform3D(Basis(Vector3.UP, PI) if enemy else Basis(), Vector3.ZERO)
	var body_s: float = s * 1.2
	var root: Transform3D = face * Transform3D(Basis().scaled(Vector3(body_s, body_s, body_s)), Vector3.ZERO)
	MeshKit.chamfer_cylinder(b, Transform3D.IDENTITY, BASE_R, 0.05, 0.015, rim, 20)
	MeshKit.chamfer_cylinder(b, Transform3D(Basis(), Vector3(0, 0.02, 0)), BASE_R - 0.03, 0.07, 0.025, team.darkened(0.15), 20, team)
	var pattern: String = str(style.get("base_pattern", ""))
	if pattern == "ring":
		MeshKit.ring(b, Transform3D(Basis(), Vector3(0, 0.092, 0)), BASE_R * 0.62, BASE_R * 0.74, rim.lerp(team, 0.35), 24)
	elif pattern == "gold":
		MeshKit.ring(b, Transform3D(Basis(), Vector3(0, 0.092, 0)), BASE_R * 0.8, BASE_R - 0.035, STUD, 24)
	# Studs face the camera on both sides.
	for i: int in star:
		var x: float = (float(i) - float(star - 1) * 0.5) * 0.1
		MeshKit.sphere(b, Transform3D(Basis(), Vector3(x, 0.075, 0.25)), 0.038, STUD, 8, 4)
	var feet: float = 0.07 / 1.2
	match def.role:
		UnitDef.Role.TANK:
			MeshKit.pill(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.125, 0.3, body_col)
			_head(b, root, 0.47, body_col, "helm")
			var shield: Transform3D = root * Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.13, 0.27, -0.12))
			MeshKit.rounded_box(b, shield, Vector3(0.3, 0.34, 0.06), 0.025, body_col.lightened(0.15))
			MeshKit.sphere(b, shield * Transform3D(Basis(), Vector3(0, 0.0, -0.04)), 0.045, STUD, 8, 4)
		UnitDef.Role.RANGED:
			MeshKit.pill(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.105, 0.3, body_col)
			_head(b, root, 0.46, body_col, "cap")
			_bow(b, root * Transform3D(Basis(), Vector3(0.19, 0.3, -0.02)))
			MeshKit.rod(b, root, Vector3(-0.08, 0.18, 0.1), Vector3(-0.13, 0.42, 0.14), 0.035, WOOD.darkened(0.2))
		UnitDef.Role.SPLASH:
			MeshKit.pill(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.115, 0.3, body_col)
			MeshKit.cone(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.16, 0.18, body_col.darkened(0.15))
			_head(b, root, 0.46, body_col, "")
			MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.53, 0)), 0.1, 0.16, body_col.darkened(0.25))
			MeshKit.rod(b, root, Vector3(0.18, 0.07, 0.0), Vector3(0.18, 0.5, 0.0), 0.018, WOOD)
			b.use_surface(1)
			MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(0.18, 0.55, 0.0)), 0.06, Color("#ffb04a"), 10, 5)
			b.use_surface(0)
		UnitDef.Role.HEALER:
			MeshKit.pill(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.115, 0.31, body_col)
			MeshKit.cone(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.17, 0.2, body_col.darkened(0.08))
			_head(b, root, 0.47, body_col, "")
			MeshKit.rod(b, root, Vector3(0.19, 0.07, 0.0), Vector3(0.19, 0.55, 0.0), 0.018, WOOD)
			var leaf: Transform3D = root * Transform3D(Basis().scaled(Vector3(1.0, 0.45, 0.7)).rotated(Vector3.FORWARD, 0.5), Vector3(0.22, 0.6, 0.0))
			MeshKit.sphere(b, leaf, 0.06, Color("#5fd38a"), 8, 4)
		UnitDef.Role.ASSASSIN:
			MeshKit.pill(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.1, 0.3, body_col)
			_head(b, root, 0.45, body_col, "")
			MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.4, 0.01)), 0.135, 0.24, body_col.darkened(0.3))
			MeshKit.rod(b, root, Vector3(0.14, 0.22, -0.04), Vector3(0.2, 0.34, -0.12), 0.016, STEEL)
		UnitDef.Role.PIERCE:
			MeshKit.pill(b, root * Transform3D(Basis(), Vector3(0, feet, 0)), 0.11, 0.3, body_col)
			_head(b, root, 0.46, body_col, "helm")
			MeshKit.rod(b, root, Vector3(0.17, 0.06, 0.06), Vector3(0.17, 0.62, -0.12), 0.018, WOOD)
			var tip: Vector3 = Vector3(0.17, 0.62, -0.12)
			var dir: Vector3 = (tip - Vector3(0.17, 0.06, 0.06)).normalized()
			var tb: Basis = Basis(Vector3.RIGHT, -atan2(-dir.z, dir.y))
			MeshKit.cone(b, root * Transform3D(tb, tip), 0.035, 0.12, STEEL)
	if star >= 3:
		MeshKit.ring(b, root * Transform3D(Basis(), Vector3(0, 0.26, 0)), 0.13, 0.16, STUD, 16)
	return b.commit()


static func _head(b: MeshKit.Builder, root: Transform3D, y: float, body: Color, hat: String) -> void:
	MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(0, y, 0)), 0.095, SKIN, 12, 6)
	for sx: float in [-1.0, 1.0]:
		MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(sx * 0.035, y + 0.005, -0.085)), 0.015, INK, 6, 3)
		MeshKit.sphere(b, root * Transform3D(Basis(), Vector3(sx * 0.13, y - 0.2, -0.03)), 0.035, SKIN, 8, 4)
	match hat:
		"helm":
			var helm: Transform3D = root * Transform3D(Basis().scaled(Vector3(1.0, 0.6, 1.0)), Vector3(0, y + 0.02, 0))
			MeshKit.sphere(b, helm, 0.105, STEEL, 12, 6)
		"cap":
			MeshKit.cone(b, root * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, y + 0.04, 0.01)), 0.1, 0.13, body.darkened(0.25))


static func _bow(b: MeshKit.Builder, at: Transform3D) -> void:
	var pts: Array[Vector3] = []
	for k: int in 7:
		var a: float = lerpf(-1.1, 1.1, float(k) / 6.0)
		pts.append(Vector3(0, sin(a) * 0.2, -cos(a) * 0.1))
	for k: int in pts.size() - 1:
		MeshKit.rod(b, at, pts[k], pts[k + 1], 0.016, WOOD, 5)
	MeshKit.rod(b, at, pts[0], pts[pts.size() - 1], 0.005, Color("#f2f2f6"), 4)
