class_name StageFx
extends RefCounted
## Pooled effects for the 3D field, each kind one MultiMesh so a busy battle stays a few
## draws: sparks (bursts, heals, embers, puffs, confetti), rings (splash and merge) and
## arcing arrows. Fixed pools: nothing is created while effects play.

const MAX_SPARKS: int = 64
const MAX_RINGS: int = 8
const MAX_ARROWS: int = 12
const GRAVITY: float = 3.2

var sparks: MultiMeshInstance3D
var rings: MultiMeshInstance3D
var arrows: MultiMeshInstance3D
## Share of the spark pool in use at this quality level.
var budget: float = 1.0

var _sp_pos: PackedVector3Array = PackedVector3Array()
var _sp_vel: PackedVector3Array = PackedVector3Array()
var _sp_col: PackedColorArray = PackedColorArray()
var _sp_life: PackedFloat32Array = PackedFloat32Array()
var _sp_max: PackedFloat32Array = PackedFloat32Array()
var _sp_size: PackedFloat32Array = PackedFloat32Array()
var _sp_grav: PackedFloat32Array = PackedFloat32Array()
var _sp_next: int = 0
var _rg: Array[Dictionary] = []
var _ar: Array[Dictionary] = []


func _init(parent: Node3D, mat: Material) -> void:
	var sb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rounded_box(sb, Transform3D.IDENTITY, Vector3(1, 1, 1), 0.3, Color.WHITE, 1)
	sparks = _multi(parent, sb.commit(), MAX_SPARKS, mat)
	var rb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.ring(rb, Transform3D.IDENTITY, 0.8, 1.0, Color.WHITE, 28)
	rings = _multi(parent, rb.commit(), MAX_RINGS, mat)
	var ab: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rod(ab, Transform3D.IDENTITY, Vector3(0, 0, 0.16), Vector3(0, 0, -0.12), 0.012, UnitFigure.WOOD.lightened(0.2), 4)
	MeshKit.cone(ab, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.12)), 0.03, 0.07, UnitFigure.STEEL, 6)
	MeshKit.rounded_box(ab, Transform3D(Basis(), Vector3(0, 0, 0.15)), Vector3(0.05, 0.012, 0.05), 0.004, Color("#f2f2f6"), 1)
	arrows = _multi(parent, ab.commit(), MAX_ARROWS, mat)
	_sp_pos.resize(MAX_SPARKS)
	_sp_vel.resize(MAX_SPARKS)
	_sp_col.resize(MAX_SPARKS)
	_sp_life.resize(MAX_SPARKS)
	_sp_max.resize(MAX_SPARKS)
	_sp_size.resize(MAX_SPARKS)
	_sp_grav.resize(MAX_SPARKS)
	for i: int in MAX_RINGS:
		_rg.append({"t": 0.0})
	for i: int in MAX_ARROWS:
		_ar.append({"t": 0.0})


static func _multi(parent: Node3D, mesh: Mesh, count: int, mat: Material) -> MultiMeshInstance3D:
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
	parent.add_child(node)
	return node


func live_sparks() -> int:
	var n: int = 0
	for i: int in MAX_SPARKS:
		if _sp_life[i] > 0.0:
			n += 1
	return n


func busy() -> bool:
	if live_sparks() > 0:
		return true
	for r: Dictionary in _rg:
		if float(r["t"]) > 0.0:
			return true
	for a: Dictionary in _ar:
		if float(a["t"]) > 0.0:
			return true
	return false


func clear() -> void:
	for i: int in MAX_SPARKS:
		_sp_life[i] = 0.0
	for r: Dictionary in _rg:
		r["t"] = 0.0
	for a: Dictionary in _ar:
		a["t"] = 0.0


## count sparks from at, flung outwards (and up by up) at speed, living life seconds.
func burst(at: Vector3, col: Color, count: int, speed: float, up: float = 0.6, life: float = 0.6, size: float = 0.045, gravity: float = 1.0) -> void:
	var n: int = maxi(1, int(round(count * budget)))
	for k: int in n:
		var a: float = TAU * (float(k) + randf() * 0.6) / float(n)
		var v: Vector3 = Vector3(cos(a), 0, sin(a)) * speed * randf_range(0.6, 1.0) + Vector3(0, up * randf_range(0.7, 1.2), 0)
		_spawn(at, v, col, life * randf_range(0.8, 1.0), size, gravity)


## Sparks that float up gently, for heals.
func rise(at: Vector3, col: Color, count: int) -> void:
	var n: int = maxi(1, int(round(count * budget)))
	for k: int in n:
		var off: Vector3 = Vector3(randf_range(-0.18, 0.18), randf_range(0.0, 0.2), randf_range(-0.12, 0.12))
		_spawn(at + off, Vector3(0, randf_range(0.5, 0.8), 0), col, randf_range(0.5, 0.8), 0.04, -0.15)


## Sparks that fly from one place to another, for merges.
func stream(from: Vector3, to: Vector3, col: Color, count: int, time: float) -> void:
	var n: int = maxi(1, int(round(count * budget)))
	for k: int in n:
		var v: Vector3 = (to - from) / time + Vector3(randf_range(-0.3, 0.3), GRAVITY * time * 0.5 * 0.4, randf_range(-0.3, 0.3))
		_spawn(from + Vector3(0, 0.2, 0), v, col, time, 0.05, 0.4)


func confetti(centre: Vector3, half_width: float, count: int) -> void:
	var cols: Array[Color] = [Ui.GOLD, Ui.ALLY, Ui.GOOD, Color("#f2f2f6"), Ui.ENEMY.lightened(0.2)]
	var n: int = maxi(1, int(round(count * budget)))
	for k: int in n:
		var at: Vector3 = centre + Vector3(randf_range(-half_width, half_width), 1.2 + randf() * 0.4, randf_range(-0.6, 0.6))
		_spawn(at, Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), 0), cols[k % cols.size()], 0.9, 0.05, 0.6)


func ring(at: Vector3, col: Color, radius: float, time: float = 0.35) -> void:
	for r: Dictionary in _rg:
		if float(r["t"]) <= 0.0:
			r["t"] = 1.0
			r["at"] = at
			r["col"] = col
			r["r"] = radius
			r["dur"] = time
			return


## Arrow on an arc from a to b taking time seconds; done is called when it lands.
func arrow(a: Vector3, b: Vector3, time: float, done: Callable = Callable()) -> void:
	for ar: Dictionary in _ar:
		if float(ar["t"]) <= 0.0:
			ar["t"] = 1.0
			ar["a"] = a
			ar["b"] = b
			ar["dur"] = maxf(time, 0.05)
			ar["done"] = done
			return
	if done.is_valid():
		done.call()


func _spawn(at: Vector3, vel: Vector3, col: Color, life: float, size: float, gravity: float) -> void:
	var limit: int = maxi(1, int(MAX_SPARKS * budget))
	var i: int = _sp_next % limit
	_sp_next = (i + 1) % limit
	_sp_pos[i] = at
	_sp_vel[i] = vel
	_sp_col[i] = col
	_sp_life[i] = life
	_sp_max[i] = life
	_sp_size[i] = size
	_sp_grav[i] = gravity


func update(delta: float) -> void:
	var mm: MultiMesh = sparks.multimesh
	var n: int = 0
	for i: int in MAX_SPARKS:
		if _sp_life[i] <= 0.0:
			continue
		_sp_life[i] = _sp_life[i] - delta
		if _sp_life[i] <= 0.0:
			continue
		var v: Vector3 = _sp_vel[i] + Vector3(0, -GRAVITY * _sp_grav[i] * delta, 0)
		_sp_vel[i] = v
		_sp_pos[i] = _sp_pos[i] + v * delta
		var k: float = _sp_life[i] / _sp_max[i]
		var s: float = _sp_size[i] * (0.4 + 0.6 * k)
		var spin: Basis = Basis(Vector3(0.3, 1, 0.2).normalized(), k * 7.0 + float(i))
		mm.set_instance_transform(n, Transform3D(spin.scaled(Vector3(s, s, s)), _sp_pos[i]))
		var c: Color = _sp_col[i]
		c.a = minf(1.0, k * 2.0)
		mm.set_instance_color(n, c)
		n += 1
	mm.visible_instance_count = n
	var rm: MultiMesh = rings.multimesh
	var nr: int = 0
	for r: Dictionary in _rg:
		if float(r["t"]) <= 0.0:
			continue
		r["t"] = float(r["t"]) - delta / float(r["dur"])
		if float(r["t"]) <= 0.0:
			continue
		var k: float = 1.0 - float(r["t"])
		var rad: float = float(r["r"]) * (0.3 + 0.7 * (1.0 - pow(1.0 - k, 3.0)))
		var zs: float = 1.0 / WarStage3D.sin_p()
		rm.set_instance_transform(nr, Transform3D(Basis().scaled(Vector3(rad, 1, rad * zs)), (r["at"] as Vector3) + Vector3(0, 0.02, 0)))
		var c: Color = r["col"]
		c.a = float(r["t"])
		rm.set_instance_color(nr, c)
		nr += 1
	rm.visible_instance_count = nr
	var am: MultiMesh = arrows.multimesh
	var na: int = 0
	for ar: Dictionary in _ar:
		if float(ar["t"]) <= 0.0:
			continue
		ar["t"] = float(ar["t"]) - delta / float(ar["dur"])
		if float(ar["t"]) <= 0.0:
			var done: Callable = ar.get("done", Callable())
			if done.is_valid():
				done.call()
			continue
		var k: float = 1.0 - float(ar["t"])
		var a: Vector3 = ar["a"]
		var b: Vector3 = ar["b"]
		var arc: float = 0.25 + a.distance_to(b) * 0.12
		var p: Vector3 = a.lerp(b, k) + Vector3(0, sin(k * PI) * arc, 0)
		var p2: Vector3 = a.lerp(b, minf(1.0, k + 0.05)) + Vector3(0, sin(minf(1.0, k + 0.05) * PI) * arc, 0)
		var fwd: Vector3 = (p2 - p).normalized() if p2.distance_to(p) > 0.0001 else (b - a).normalized()
		var basis: Basis = Basis.looking_at(fwd, Vector3.UP) if absf(fwd.dot(Vector3.UP)) < 0.99 else Basis()
		am.set_instance_transform(na, Transform3D(basis, p))
		am.set_instance_color(na, Color.WHITE)
		na += 1
	am.visible_instance_count = na
