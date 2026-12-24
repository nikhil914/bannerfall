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
const GRID: int = 13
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
	var parts: Dictionary = UnitLife.PARTS.get(id, {})
	for key: String in ["eyes", "line_a", "grip_a", "move_a", "line_b", "grip_b", "move_b", "spark", "spark_color"]:
		if parts.has(key):
			m.set_shader_parameter(key, parts[key])
	return m


## A one by one quad whose origin is at the feet, so squash and tilt turn around them. It has
## enough points inside for the shader to bend it into a pose.
static func quad() -> QuadMesh:
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset = Vector3(0, FEET - 0.5, 0)
	q.subdivide_width = GRID
	q.subdivide_depth = GRID
	return q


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
