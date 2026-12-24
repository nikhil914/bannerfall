class_name StageFx
extends RefCounted
## Pooled effects for the 3D field, each kind one MultiMesh so a busy battle stays a few
## draws: sparks (bursts, heals, embers, puffs, confetti), rings (splash and merge) and
## arcing arrows, blade cuts, streaks and soft lights. Fixed pools: nothing is created while effects play.

const MAX_SPARKS: int = 96
const MAX_RINGS: int = 8
const MAX_ARROWS: int = 12
const MAX_CUTS: int = 12
const MAX_STREAKS: int = 40
const MAX_GLOWS: int = 32
const GRAVITY: float = 3.2

var sparks: MultiMeshInstance3D
var rings: MultiMeshInstance3D
var arrows: MultiMeshInstance3D
var cuts: MultiMeshInstance3D
var streaks: MultiMeshInstance3D
var glows: MultiMeshInstance3D
## The camera's axes: cuts, streaks and lights lie flat on the screen and in front of the units.
var face: Basis = Basis()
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
var _cu: Array[Dictionary] = []
var _st: Array[Dictionary] = []
var _gl: Array[Dictionary] = []
var _balls: Array[Dictionary] = []
## Shown for one frame: [from, to, width, colour], [at, radius, colour] and [at, direction].
var _held_streaks: Array[Array] = []
var _held_glows: Array[Array] = []
var _held_arrows: Array[Array] = []


func _init(parent: Node3D, mat: Material) -> void:
	var sb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.sphere(sb, Transform3D.IDENTITY, 0.6, Color.WHITE, 6, 3)
	sparks = _multi(parent, sb.commit(), MAX_SPARKS, mat)
	var rb: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.ring(rb, Transform3D.IDENTITY, 0.8, 1.0, Color.WHITE, 28)
	rings = _multi(parent, rb.commit(), MAX_RINGS, mat)
	var ab: MeshKit.Builder = MeshKit.Builder.new()
	MeshKit.rod(ab, Transform3D.IDENTITY, Vector3(0, 0, 0.16), Vector3(0, 0, -0.12), 0.012, UnitFigure.WOOD.lightened(0.2), 4)
	MeshKit.cone(ab, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.12)), 0.03, 0.07, UnitFigure.STEEL, 6)
	MeshKit.cone(ab, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0.17)), 0.032, 0.11, Color("#f2f2f6"), 5)
	arrows = _multi(parent, ab.commit(), MAX_ARROWS, mat)
	cuts = _multi(parent, _cut_mesh(), MAX_CUTS, mat)
	streaks = _multi(parent, _streak_mesh(), MAX_STREAKS, mat)
	glows = _multi(parent, _glow_mesh(), MAX_GLOWS, mat)
	glows.sorting_offset = 20.0
	streaks.sorting_offset = 21.0
	arrows.sorting_offset = 22.0
	cuts.sorting_offset = 23.0
	for i: int in MAX_CUTS:
		_cu.append({"t": 0.0})
	for i: int in MAX_STREAKS:
		_st.append({"t": 0.0})
	for i: int in MAX_GLOWS:
		_gl.append({"t": 0.0})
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


## Crescent on the xy plane that opens to the right: sharp and bright outside, gone inside.
static func _cut_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var steps: int = 14
	for i: int in steps + 1:
		var u: float = float(i) / steps
		var a: float = lerpf(-1.15, 1.15, u)
		var thick: float = 0.34 * sin(u * PI)
		var d: Vector3 = Vector3(cos(a), sin(a), 0)
		var shown: float = smoothstep(0.0, 0.55, u)
		b.add(d * (1.0 - thick), Vector3.BACK, Color(1, 1, 1, 0.0))
		b.add(d * (1.0 - thick * 0.35), Vector3.BACK, Color(1, 1, 1, 0.8 * shown))
		b.add(d, Vector3.BACK, Color(1, 1, 1, shown))
	for i: int in steps:
		var k: int = i * 3
		b.quad(k, k + 1, k + 4, k + 3)
		b.quad(k + 1, k + 2, k + 5, k + 4)
	return b.commit()


## From x 0 to 1: a faint thin tail that grows into a bright head.
static func _streak_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	b.add(Vector3.ZERO, Vector3.BACK, Color(1, 1, 1, 0.1))
	b.add(Vector3(0.75, -0.5, 0), Vector3.BACK, Color.WHITE)
	b.add(Vector3(1, 0, 0), Vector3.BACK, Color.WHITE)
	b.add(Vector3(0.75, 0.5, 0), Vector3.BACK, Color.WHITE)
	b.quad(0, 1, 2, 3)
	return b.commit()


static func _glow_mesh() -> ArrayMesh:
	var b: MeshKit.Builder = MeshKit.Builder.new()
	var sides: int = 14
	b.add(Vector3.ZERO, Vector3.BACK, Color.WHITE)
	for s: int in sides + 1:
		var a: float = TAU * s / sides
		b.add(Vector3(cos(a), sin(a), 0) * 0.55, Vector3.BACK, Color(1, 1, 1, 0.75))
		b.add(Vector3(cos(a), sin(a), 0), Vector3.BACK, Color(1, 1, 1, 0.0))
	for s: int in sides:
		var k: int = 1 + s * 2
		b.tri(0, k, k + 2)
		b.quad(k, k + 1, k + 3, k + 2)
	return b.commit()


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
	return not _balls.is_empty()


func clear() -> void:
	for i: int in MAX_SPARKS:
		_sp_life[i] = 0.0
	for r: Dictionary in _rg:
		r["t"] = 0.0
	for list: Array[Dictionary] in [_ar, _cu, _st, _gl]:
		for a: Dictionary in list:
			a["t"] = 0.0
	_balls.clear()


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


static func _free(list: Array[Dictionary]) -> Dictionary:
	for e: Dictionary in list:
		if float(e["t"]) <= 0.0:
			return e
	return {}


## A blade cut: a crescent around at that sweeps along angle (radians on the screen).
func cut(at: Vector3, angle: float, radius: float, col: Color, time: float = 0.16, sweep: float = 1.1) -> void:
	var e: Dictionary = _free(_cu)
	if not e.is_empty():
		e.merge({"t": 1.0, "at": at, "angle": angle, "r": radius, "col": col, "dur": time, "sweep": sweep}, true)


## A streak from a to b whose tail catches up with its head.
func streak(a: Vector3, b: Vector3, width: float, col: Color, time: float = 0.14) -> void:
	var e: Dictionary = _free(_st)
	if not e.is_empty():
		e.merge({"t": 1.0, "a": a, "b": b, "w": width, "col": col, "dur": time}, true)


## Hard sparks that fly off along dir (on the screen plane), as from steel on steel.
func shards(at: Vector3, dir: Vector3, col: Color, count: int, far: float = 0.42) -> void:
	var flat: Vector3 = Vector3(dir.dot(face.x), dir.dot(face.y), 0.0)
	var base: float = flat.angle_to(Vector3.RIGHT) * (1.0 if flat.y >= 0.0 else -1.0) if flat.length() > 0.01 else PI * 0.5
	for k: int in maxi(2, int(round(count * budget))):
		var a: float = base + randf_range(-1.1, 1.1)
		var d: Vector3 = face.x * cos(a) + face.y * sin(a)
		streak(at + d * 0.08, at + d * far * randf_range(0.6, 1.1), 0.045, col, randf_range(0.12, 0.2))


## A soft light that opens to radius and fades.
func glow(at: Vector3, radius: float, col: Color, time: float = 0.2) -> void:
	var e: Dictionary = _free(_gl)
	if not e.is_empty():
		e.merge({"t": 1.0, "at": at, "r": radius, "col": col, "dur": time}, true)


## Smoke: a few big soft puffs that drift up and out.
func smoke(at: Vector3, col: Color, count: int, size: float = 0.16) -> void:
	for k: int in maxi(1, int(round(count * budget))):
		var off: Vector3 = Vector3(randf_range(-0.14, 0.14), randf_range(0.0, 0.3), randf_range(-0.05, 0.05))
		glow(at + off, size * randf_range(0.8, 1.3), col, randf_range(0.3, 0.45))


## A ball of light that flies from a to b with a tail.
func ball(a: Vector3, b: Vector3, time: float, radius: float, col: Color, core: Color, arc: float = 0.25) -> void:
	_balls.append({"t": 1.0, "a": a, "b": b, "dur": maxf(time, 0.05), "r": radius, "col": col, "core": core, "arc": arc})


func hold_streak(a: Vector3, b: Vector3, width: float, col: Color) -> void:
	_held_streaks.append([a, b, width, col])


func hold_glow(at: Vector3, radius: float, col: Color) -> void:
	_held_glows.append([at, radius, col])


func hold_arrow(at: Vector3, dir: Vector3) -> void:
	_held_arrows.append([at, dir])


## An arrow that stays in its target for a moment and shivers.
func stick(at: Vector3, dir: Vector3, time: float) -> void:
	var e: Dictionary = _free(_ar)
	if not e.is_empty():
		e.merge({"t": 1.0, "a": at, "b": at, "dir": dir, "dur": time, "stuck": true, "done": Callable()}, true)


## Arrow on an arc from a to b taking time seconds; done is called when it lands.
func arrow(a: Vector3, b: Vector3, time: float, done: Callable = Callable()) -> void:
	for ar: Dictionary in _ar:
		if float(ar["t"]) <= 0.0:
			ar["t"] = 1.0
			ar["a"] = a
			ar["b"] = b
			ar["dur"] = maxf(time, 0.05)
			ar["done"] = done
			ar["stuck"] = false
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
		if bool(ar.get("stuck", false)):
			var shiver: float = 0.35 * exp(-k * 7.0) * sin(k * 60.0)
			_put_arrow(am, na, ar["a"], (ar["dir"] as Vector3).rotated(face.z, shiver), minf(1.0, float(ar["t"]) * 4.0))
			na += 1
			continue
		var a: Vector3 = ar["a"]
		var b: Vector3 = ar["b"]
		var arc: float = 0.06 + a.distance_to(b) * 0.08
		var p: Vector3 = a.lerp(b, k) + Vector3(0, sin(k * PI) * arc, 0)
		var p2: Vector3 = a.lerp(b, minf(1.0, k + 0.05)) + Vector3(0, sin(minf(1.0, k + 0.05) * PI) * arc, 0)
		var fwd: Vector3 = (p2 - p).normalized() if p2.distance_to(p) > 0.0001 else (b - a).normalized()
		# A shot arrow bends to and fro on its way, more at the start.
		fwd = fwd.rotated(face.z, 0.12 * (1.0 - k) * sin(k * 34.0))
		_put_arrow(am, na, p, fwd, 1.0)
		if k > 0.1:
			hold_streak(p - fwd * 0.5 * minf(k * 2.0, 1.0), p, 0.03, Color(1, 1, 1, 0.55))
		na += 1
	for h: Array in _held_arrows:
		if na < MAX_ARROWS:
			_put_arrow(am, na, h[0], h[1], 1.0)
			na += 1
	am.visible_instance_count = na
	_held_arrows.clear()
	_update_balls(delta)
	_update_flat(delta)


func _put_arrow(mm: MultiMesh, n: int, at: Vector3, fwd: Vector3, alpha: float) -> void:
	var basis: Basis = Basis.looking_at(fwd, Vector3.UP) if absf(fwd.dot(Vector3.UP)) < 0.99 else Basis()
	mm.set_instance_transform(n, Transform3D(basis.scaled(Vector3.ONE * 1.15), at + face.z * 0.6))
	mm.set_instance_color(n, Color(1, 1, 1, alpha))


func _update_balls(delta: float) -> void:
	for i: int in range(_balls.size() - 1, -1, -1):
		var e: Dictionary = _balls[i]
		e["t"] = float(e["t"]) - delta / float(e["dur"])
		if float(e["t"]) <= 0.0:
			_balls.remove_at(i)
			continue
		var k: float = 1.0 - float(e["t"])
		var at: Vector3 = _on_way(e, k)
		var r: float = float(e["r"]) * (1.0 + 0.15 * sin(k * 40.0))
		for tail: int in 3:
			var back: float = maxf(0.0, k - 0.1 * (tail + 1))
			hold_glow(_on_way(e, back), r * (0.85 - 0.2 * tail), Color(e["col"], 0.5 - 0.13 * tail))
		hold_glow(at, r * 1.5, Color(e["col"], 0.9))
		hold_glow(at, r * 0.8, e["core"])
		if randf() < 0.7 * budget:
			_spawn(at + face.z * 0.5, Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.4), 0.0), e["col"], 0.3, 0.035, 0.2)


static func _on_way(e: Dictionary, k: float) -> Vector3:
	return (e["a"] as Vector3).lerp(e["b"], k) + Vector3(0, sin(k * PI) * float(e["arc"]), 0)


## Everything that lies flat on the screen: cuts, streaks and lights.
func _update_flat(delta: float) -> void:
	var front: Vector3 = face.z * 0.8
	var n: int = 0
	var mm: MultiMesh = cuts.multimesh
	for e: Dictionary in _cu:
		if not _tick(e, delta):
			continue
		var k: float = 1.0 - float(e["t"])
		var out: float = 1.0 - pow(1.0 - k, 3.0)
		var r: float = float(e["r"]) * (0.75 + 0.25 * out)
		var turn: Basis = Basis(Vector3.BACK, float(e["angle"]) + float(e["sweep"]) * (out - 0.6))
		mm.set_instance_transform(n, Transform3D(face * turn * Basis.from_scale(Vector3(r, r, 1.0)), (e["at"] as Vector3) + front))
		var c: Color = e["col"]
		c.a *= minf(1.0, float(e["t"]) * 1.8)
		mm.set_instance_color(n, c)
		n += 1
	mm.visible_instance_count = n
	n = 0
	mm = streaks.multimesh
	for e: Dictionary in _st:
		if not _tick(e, delta):
			continue
		var k: float = 1.0 - float(e["t"])
		var a: Vector3 = e["a"]
		var b: Vector3 = e["b"]
		_put_streak(mm, n, a.lerp(b, k * k * 0.9), a.lerp(b, minf(1.0, 0.35 + k * 2.2)), float(e["w"]) * (1.0 - 0.5 * k), Color(e["col"], (e["col"] as Color).a * minf(1.0, float(e["t"]) * 2.0)))
		n += 1
	for h: Array in _held_streaks:
		if n < MAX_STREAKS:
			_put_streak(mm, n, h[0], h[1], h[2], h[3])
			n += 1
	mm.visible_instance_count = n
	_held_streaks.clear()
	n = 0
	mm = glows.multimesh
	for e: Dictionary in _gl:
		if not _tick(e, delta) or n >= MAX_GLOWS:
			continue
		var k: float = 1.0 - float(e["t"])
		var r: float = float(e["r"]) * (0.45 + 0.55 * (1.0 - pow(1.0 - k, 3.0)))
		_put_glow(mm, n, (e["at"] as Vector3) + Vector3(0, 0.08 * k, 0), r, Color(e["col"], (e["col"] as Color).a * float(e["t"])))
		n += 1
	for h: Array in _held_glows:
		if n < MAX_GLOWS:
			_put_glow(mm, n, h[0], h[1], h[2])
			n += 1
	mm.visible_instance_count = n
	_held_glows.clear()


static func _tick(e: Dictionary, delta: float) -> bool:
	if float(e["t"]) <= 0.0:
		return false
	e["t"] = float(e["t"]) - delta / float(e["dur"])
	return float(e["t"]) > 0.0


func _put_streak(mm: MultiMesh, n: int, a: Vector3, b: Vector3, width: float, col: Color) -> void:
	var along: Vector3 = b - a
	along -= face.z * along.dot(face.z)
	if along.length() < 0.001:
		along = face.x * 0.001
	var across: Vector3 = face.z.cross(along).normalized() * width
	mm.set_instance_transform(n, Transform3D(Basis(along, across, face.z), a + face.z * 0.8))
	mm.set_instance_color(n, col)


func _put_glow(mm: MultiMesh, n: int, at: Vector3, r: float, col: Color) -> void:
	mm.set_instance_transform(n, Transform3D(face * Basis.from_scale(Vector3(r, r, 1.0)), at + face.z * 0.8))
	mm.set_instance_color(n, col)
