class_name UnitPicture
extends RefCounted
## The clay picture of a unit, at res://assets/units/<unit id>.png. The field stands it on a
## plinth, cards show the bust. A unit without a picture falls back to its figure and emblem.
## Pictures are square, transparent and share one anchor, so every unit has the same size.

const DIR: String = "res://assets/units/"
const SHADER: Shader = preload("res://view/shaders/unit_sprite.gdshader")
const SIZE: int = 512
## Where the feet stand and where the tallest part may end, as shares of the picture height.
const FEET: float = 448.0 / 512.0
const TOP: float = 72.0 / 512.0
## Head and shoulders for cards: middle, top and height, as shares of the picture.
const GRID: int = 14
const BUST_X: float = 0.51
const BUST_Y: float = 0.125
const BUST_H: float = 0.49

## Kept for good: a canvas draw call holds no reference, so a texture nobody keeps turns white.
static var _textures: Dictionary = {}


static func path(id: String) -> String:
	return "%s%s.png" % [DIR, id]


static func texture(def: UnitDef) -> Texture2D:
	if not _textures.has(def.id):
		_textures[def.id] = load(path(def.id)) if ResourceLoader.exists(path(def.id)) else null
	return _textures[def.id]


static func material(id: String, tex: Texture2D, paint: int) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("picture", tex)
	m.set_shader_parameter("paint", paint)
	m.set_shader_parameter("bronze", Looks.BRONZE)
	if ResourceLoader.exists(path(id + "_weapon")):
		m.set_shader_parameter("weapon", load(path(id + "_weapon")))
		m.set_shader_parameter("loose", true)
	var parts: Dictionary = UnitLife.PARTS.get(id, {})
	for key: String in ["eyes", "line_a", "grip_a", "move_a", "line_b", "grip_b", "move_b", "twin", "spark", "spark_color"]:
		if parts.has(key):
			m.set_shader_parameter(key, parts[key])
	return m


## A one by one square whose origin is at the feet, so squash and tilt turn around them. It has
## enough points inside for the shader to bend it into a pose.
static func quad() -> ArrayMesh:
	var v: PackedVector3Array = PackedVector3Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var piece: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	_grid(GRID, 0.0, v, uv, piece, index)
	# The loose weapon, drawn over the body.
	_grid(1, 1.0, v, uv, piece, index)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = piece
	a[Mesh.ARRAY_INDEX] = index
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	# A turned weapon and a lifted staff reach past the picture.
	m.custom_aabb = AABB(Vector3(-0.8, -0.4, -0.2), Vector3(1.6, 1.7, 0.4))
	return m


static func _grid(cells: int, piece: float, v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, index: PackedInt32Array) -> void:
	var first: int = v.size()
	for y: int in cells + 1:
		for x: int in cells + 1:
			var at: Vector2 = Vector2(x, y) / float(cells)
			v.append(Vector3(at.x - 0.5, FEET - at.y, 0.0))
			uv.append(at)
			uv2.append(Vector2(piece, 0.0))
	for y: int in cells:
		for x: int in cells:
			var k: int = first + y * (cells + 1) + x
			index.append_array([k, k + 1, k + cells + 1, k + 1, k + cells + 2, k + cells + 1])


## Part of the picture that fills a rect of this shape with head and shoulders.
static func bust_region(rect_size: Vector2) -> Rect2:
	var h: float = BUST_H * SIZE
	var w: float = minf(h * rect_size.x / maxf(rect_size.y, 1.0), float(SIZE))
	h = w * rect_size.y / maxf(rect_size.x, 1.0)
	var x: float = clampf(BUST_X * SIZE - w * 0.5, 0.0, SIZE - w)
	return Rect2(x, BUST_Y * SIZE, w, h)


## Draws the bust into rect. False when the unit has no picture. The canvas item needs a
## mipmap filter, or the picture shimmers at card size.
static func draw_bust(ci: CanvasItem, rect: Rect2, def: UnitDef, alpha: float = 1.0) -> bool:
	var tex: Texture2D = texture(def)
	if tex == null:
		return false
	ci.draw_texture_rect_region(tex, rect, bust_region(rect.size), Color(1, 1, 1, alpha))
	return true
