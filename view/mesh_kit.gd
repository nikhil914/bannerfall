class_name MeshKit
extends RefCounted
## Builds the soft toy shapes of the 3D field in code: rounded boxes, chamfered cylinders,
## pills, spheres, cones, discs and blob shadows. Shapes are appended to a Builder with a
## transform and a colour, so one figure or one board becomes one mesh and one draw.
## Lower faces get darker vertex colour as painted-in ambient occlusion.

const AO_LOW: float = 0.72
## Worn edges: how much lighter the colour gets on the bevel of a box or cylinder.
const EDGE_LIGHT: float = 0.1

static var _cache: Dictionary = {}


## Collects triangles from many shapes, then makes one ArrayMesh surface per material slot.
class Builder:
	extends RefCounted
	var surfaces: Array[Dictionary] = []
	## Light of its own for the shapes added next, 0 for plain clay. Kept in uv.y.
	var shine: float = 0.0
	var _cur: int = 0
	var _v: PackedVector3Array = PackedVector3Array()
	var _n: PackedVector3Array = PackedVector3Array()
	var _c: PackedColorArray = PackedColorArray()
	var _uv: PackedVector2Array = PackedVector2Array()
	var _i: PackedInt32Array = PackedInt32Array()

	func _init() -> void:
		surfaces.append({})

	## Further shapes go into surface slot (0 is the default).
	func use_surface(slot: int) -> void:
		_stash()
		while surfaces.size() <= slot:
			surfaces.append({})
		_cur = slot
		var s: Dictionary = surfaces[slot]
		_v = s.get("v", PackedVector3Array())
		_n = s.get("n", PackedVector3Array())
		_c = s.get("c", PackedColorArray())
		_uv = s.get("uv", PackedVector2Array())
		_i = s.get("i", PackedInt32Array())

	func _stash() -> void:
		surfaces[_cur] = {"v": _v, "n": _n, "c": _c, "uv": _uv, "i": _i}

	func vertex_count() -> int:
		_stash()
		var n: int = 0
		for s: Dictionary in surfaces:
			n += (s.get("v", PackedVector3Array()) as PackedVector3Array).size()
		return n

	func add(v: Vector3, n: Vector3, c: Color, uv: Vector2 = Vector2.ZERO) -> int:
		_v.append(v)
		_n.append(n)
		_c.append(c)
		_uv.append(uv + Vector2(0, shine))
		return _v.size() - 1

	## Adds a triangle whose corners run counter-clockwise seen from outside. Godot's front
	## faces are clockwise, so the last two swap here.
	func tri(a: int, b: int, c: int) -> void:
		_i.append(a)
		_i.append(c)
		_i.append(b)

	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c)
		tri(a, c, d)

	func commit() -> ArrayMesh:
		_stash()
		var mesh: ArrayMesh = ArrayMesh.new()
		for s: Dictionary in surfaces:
			var v: PackedVector3Array = s.get("v", PackedVector3Array())
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			if v.is_empty():
				# Keep slot numbers stable for materials: an empty slot gets one degenerate triangle.
				arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
				arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
				arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
				arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
			else:
				arrays[Mesh.ARRAY_VERTEX] = v
				arrays[Mesh.ARRAY_NORMAL] = s["n"]
				arrays[Mesh.ARRAY_COLOR] = s["c"]
				arrays[Mesh.ARRAY_TEX_UV] = s["uv"]
				arrays[Mesh.ARRAY_INDEX] = s["i"]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


static func ao(c: Color, n: Vector3, y_frac: float = 1.0) -> Color:
	var k: float = lerpf(AO_LOW, 1.0, clampf(n.y * 0.5 + 0.5, 0.0, 1.0) * 0.7 + clampf(y_frac, 0.0, 1.0) * 0.3)
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## Colour of a point on a bevel, where the clay is worn a little lighter. bevel is 0 on a flat
## face and 1 on the edge itself.
static func worn(c: Color, bevel: float) -> Color:
	return c.lightened(EDGE_LIGHT * clampf(bevel, 0.0, 1.0))


## Corner samples of one axis of a rounded box: straight middle, curved ends.
static func _axis(h: float, r: float, seg: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for k: int in seg + 1:
		out.append(-h + r * (1.0 - cos(PI * 0.5 * k / seg)))
	for k: int in range(seg, -1, -1):
		out.append(h - r * (1.0 - cos(PI * 0.5 * k / seg)))
	return out


## Box of full size `size` whose edges are rounded with radius bevel. Centre at the origin.
static func rounded_box(b: Builder, xf: Transform3D, size: Vector3, bevel: float, col: Color, seg: int = 2) -> void:
	var h: Vector3 = size * 0.5
	var r: float = minf(bevel, minf(h.x, minf(h.y, h.z)))
	var inner: Vector3 = h - Vector3(r, r, r)
	var faces: Array = [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
	]
	var basis: Basis = xf.basis
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hu: float = absf(h.dot(u))
		var hv: float = absf(h.dot(v))
		var hn: float = absf(h.dot(n))
		var us: PackedFloat32Array = _axis(hu, minf(r, hu), seg)
		var vs: PackedFloat32Array = _axis(hv, minf(r, hv), seg)
		var base: int = -1
		for j: int in vs.size():
			for i: int in us.size():
				var p: Vector3 = n * hn + u * us[i] + v * vs[j]
				var q: Vector3 = Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
				var d: Vector3 = p - q
				var nn: Vector3 = d.normalized() if d.length() > 0.0001 else n
				var pos: Vector3 = q + nn * r
				var wn: Vector3 = (basis * nn).normalized()
				var idx: int = b.add(xf * pos, wn, ao(worn(col, (1.0 - nn.dot(n)) * 3.4), wn, (pos.y + h.y) / maxf(size.y, 0.0001)))
				if base < 0:
					base = idx
		var w: int = us.size()
		for j: int in vs.size() - 1:
			for i: int in w - 1:
				var a: int = base + j * w + i
				b.quad(a, a + w, a + w + 1, a + 1)


## Upright cylinder of radius and height with chamfered top and bottom rims. Base at y = 0.
static func chamfer_cylinder(b: Builder, xf: Transform3D, radius: float, height: float, chamfer: float, col: Color, sides: int = 18, top_col: Color = Color(0, 0, 0, 0)) -> void:
	var c: float = minf(chamfer, minf(radius * 0.5, height * 0.5))
	var top: Color = top_col if top_col.a > 0.0 else col
	# Profile from bottom centre round to top centre: (radius, y)
	var prof: Array[Vector2] = [Vector2(0, 0), Vector2(radius - c, 0), Vector2(radius, c), Vector2(radius, height - c), Vector2(radius - c, height), Vector2(0, height)]
	var norms: Array[Vector2] = [Vector2(0, -1), Vector2(0.4, -1).normalized(), Vector2(1, -0.4).normalized(), Vector2(1, 0.4).normalized(), Vector2(0.4, 1).normalized(), Vector2(0, 1)]
	_lathe(b, xf, prof, norms, col, top, sides)


## Surface of revolution around the y axis from a profile of (radius, y) points with their normals.
static func _lathe(b: Builder, xf: Transform3D, prof: Array[Vector2], norms: Array[Vector2], col: Color, top: Color, sides: int) -> void:
	var rows: Array[int] = []
	var hmax: float = 0.0001
	for p: Vector2 in prof:
		hmax = maxf(hmax, p.y)
	for k: int in prof.size():
		var start: int = -1
		for s: int in sides + 1:
			var a: float = TAU * s / sides
			var dir: Vector3 = Vector3(cos(a), 0, sin(a))
			var p: Vector3 = dir * prof[k].x + Vector3.UP * prof[k].y
			var n: Vector3 = (dir * norms[k].x + Vector3.UP * norms[k].y).normalized()
			var wn: Vector3 = (xf.basis * n).normalized()
			var cc: Color = top if norms[k].y > 0.9 or (k > 0 and norms[k].y > 0.5 and prof[k].y >= hmax - 0.0001) else col
			var idx: int = b.add(xf * p, wn, ao(cc, wn, prof[k].y / hmax))
			if start < 0:
				start = idx
		rows.append(start)
	for k: int in prof.size() - 1:
		# The camera never sees flat undersides, and a row that ends in a point needs one
		# triangle per side, not two.
		if norms[k].y < -0.99 and prof[k].x < 0.001 and is_equal_approx(prof[k].y, prof[k + 1].y):
			continue
		for s: int in sides:
			var a0: int = rows[k] + s
			var b0: int = rows[k + 1] + s
			if prof[k].x > 0.001:
				b.tri(a0, b0 + 1, a0 + 1)
			if prof[k + 1].x > 0.001:
				b.tri(a0, b0, b0 + 1)


## Capsule standing on y = 0 with total height and radius.
static func pill(b: Builder, xf: Transform3D, radius: float, height: float, col: Color, sides: int = 14, rings: int = 4) -> void:
	var prof: Array[Vector2] = []
	var norms: Array[Vector2] = []
	var mid: float = maxf(height - radius * 2.0, 0.0)
	for k: int in rings + 1:
		var a: float = -PI * 0.5 + PI * 0.5 * k / rings
		prof.append(Vector2(cos(a) * radius, radius + sin(a) * radius))
		norms.append(Vector2(cos(a), sin(a)))
	for k: int in rings + 1:
		var a: float = PI * 0.5 * k / rings
		prof.append(Vector2(cos(a) * radius, radius + mid + sin(a) * radius))
		norms.append(Vector2(cos(a), sin(a)))
	_lathe(b, xf, prof, norms, col, col, sides)


static func sphere(b: Builder, xf: Transform3D, radius: float, col: Color, sides: int = 12, rings: int = 6) -> void:
	var prof: Array[Vector2] = []
	var norms: Array[Vector2] = []
	for k: int in rings + 1:
		var a: float = -PI * 0.5 + PI * k / rings
		prof.append(Vector2(cos(a) * radius, radius + sin(a) * radius))
		norms.append(Vector2(cos(a), sin(a)))
	var t: Transform3D = xf * Transform3D(Basis(), Vector3(0, -radius, 0))
	_lathe(b, t, prof, norms, col, col, sides)


## Cone with its base on y = 0.
static func cone(b: Builder, xf: Transform3D, radius: float, height: float, col: Color, sides: int = 12) -> void:
	var slope: Vector2 = Vector2(height, radius).normalized()
	var prof: Array[Vector2] = [Vector2(0, 0), Vector2(radius, 0), Vector2(radius, 0), Vector2(0.0001, height)]
	var norms: Array[Vector2] = [Vector2(0, -1), Vector2(0, -1), slope, slope]
	_lathe(b, xf, prof, norms, col, col, sides)


## Thin cylinder from a to b, for staffs, poles, pikes and bow strings.
static func rod(b: Builder, xf: Transform3D, from: Vector3, to: Vector3, radius: float, col: Color, sides: int = 6) -> void:
	var d: Vector3 = to - from
	var len: float = d.length()
	if len < 0.0001:
		return
	var y: Vector3 = d / len
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z: Vector3 = x.cross(y)
	var t: Transform3D = xf * Transform3D(Basis(x, y, z), from)
	var prof: Array[Vector2] = [Vector2(radius, 0), Vector2(radius, len)]
	var norms: Array[Vector2] = [Vector2(1, 0), Vector2(1, 0)]
	_lathe(b, t, prof, norms, col, col, sides)


## Flat disc on y = 0 facing up, colour fading from centre to rim (alpha too).
static func disc(b: Builder, xf: Transform3D, radius: float, centre: Color, rim: Color, sides: int = 20) -> void:
	var n: Vector3 = (xf.basis * Vector3.UP).normalized()
	var c: int = b.add(xf * Vector3.ZERO, n, centre, Vector2(0.5, 0.5))
	var first: int = -1
	for s: int in sides + 1:
		var a: float = TAU * s / sides
		var i: int = b.add(xf * Vector3(cos(a) * radius, 0, sin(a) * radius), n, rim, Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))
		if first < 0:
			first = i
	for s: int in sides:
		b.tri(c, first + s + 1, first + s)


## Flat ring on y = 0 between two radii.
static func ring(b: Builder, xf: Transform3D, inner: float, outer: float, col: Color, sides: int = 24) -> void:
	var n: Vector3 = (xf.basis * Vector3.UP).normalized()
	var first: int = -1
	for s: int in sides + 1:
		var a: float = TAU * s / sides
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		var i: int = b.add(xf * (d * inner), n, col)
		b.add(xf * (d * outer), n, col)
		if first < 0:
			first = i
	for s: int in sides:
		var a0: int = first + s * 2
		b.quad(a0, a0 + 2, a0 + 3, a0 + 1)


## Square outline on y = 0 with rounded corners, for place highlights.
static func frame(b: Builder, xf: Transform3D, half: float, width: float, col: Color) -> void:
	var n: Vector3 = (xf.basis * Vector3.UP).normalized()
	var o: float = half
	var i: float = half - width
	var outer: Array[Vector3] = [Vector3(-o, 0, -o), Vector3(o, 0, -o), Vector3(o, 0, o), Vector3(-o, 0, o)]
	var inner: Array[Vector3] = [Vector3(-i, 0, -i), Vector3(i, 0, -i), Vector3(i, 0, i), Vector3(-i, 0, i)]
	for k: int in 4:
		var a: int = b.add(xf * outer[k], n, col)
		var b1: int = b.add(xf * outer[(k + 1) % 4], n, col)
		var c: int = b.add(xf * inner[(k + 1) % 4], n, col)
		var d: int = b.add(xf * inner[k], n, col)
		b.quad(d, c, b1, a)


## Soft round shadow: a disc fading from dark centre to a clear rim. Shared and cached.
static func blob_shadow_quad() -> ArrayMesh:
	if _cache.has("blob"):
		return _cache["blob"]
	var b: Builder = Builder.new()
	disc(b, Transform3D.IDENTITY, 0.5, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), 20)
	var m: ArrayMesh = b.commit()
	_cache["blob"] = m
	return m


## Cached mesh by key; make builds it on first use.
static func cached(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func clear_cache() -> void:
	_cache.clear()
