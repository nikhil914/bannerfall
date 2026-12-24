class_name UnitCard
extends Button
## A shop card: unit bust with its role badge, name, role and price. Dots count the copies you own, and a gold
## frame marks a card that would merge three. Short of gold, it dims and says how much is needed.

const HEIGHT: float = 306.0

var def: UnitDef
var gold: int = 0
## Copies at 1 star on the field and bench.
var owned: int = 0
var _time: float = 0.0
var _face: Control
var _pop: float = 0.0


func setup(unit: UnitDef, have_gold: int, copies: int = 0) -> void:
	def = unit
	gold = have_gold
	owned = copies
	theme_type_variation = &"Secondary"
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _face == null:
		_face = Control.new()
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.set_anchors_preset(Control.PRESET_FULL_RECT)
		_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_face.draw.connect(_draw_face)
		add_child(_face)
	var short: bool = gold < def.cost
	accessibility_name = (Strings.BUY_SHORT_SPOKEN % [def.title, def.cost]) if short else (Strings.BUY_SPOKEN % [def.title, UnitInfo.role_name(def.role), def.cost])
	if merges():
		accessibility_name += Strings.MERGE_SPOKEN
	elif owned > 0:
		accessibility_name += Strings.COPIES_SPOKEN % owned
	_face.queue_redraw()


## Hiring this one makes three.
func merges() -> bool:
	return owned >= 2 and affordable()


func affordable() -> bool:
	return def != null and gold >= def.cost


func bonk() -> void:
	_pop = 1.0


func _process(delta: float) -> void:
	if merges() and not Ui.reduce_motion():
		_time += delta
		_face.queue_redraw()
	if _pop > 0.0:
		_pop = maxf(0.0, _pop - delta / Ui.BASE)
		_face.position.x = 0.0 if Ui.reduce_motion() else sin(_pop * TAU * 3.0) * 10.0 * _pop
		_face.queue_redraw()


func _draw_face() -> void:
	if def == null:
		return
	var font: Font = get_theme_default_font()
	var short: bool = not affordable()
	var alpha: float = 0.5 if short else 1.0
	var w: float = _face.size.x
	var name_size: int = fit(font, def.title, w - 20.0, Ui.fs(Ui.FONT_CAPTION) + 2)
	var role: String = UnitInfo.role_name(def.role)
	var role_size: int = fit(font, role, w - 24.0, Ui.fs(Ui.FONT_CAPTION) - 4)
	var price: String = str(def.cost) if not short else Strings.NEED_GOLD % def.cost
	var psize: int = fit(font, price, w - 76.0, mini(Ui.fs(Ui.FONT_SMALL), 50))
	# The picture gives way when the text is large.
	var text_h: float = name_size * 1.1 + role_size * 1.15 + psize * 0.8 + 50.0
	var tile: Rect2 = Rect2(12.0, 12.0, w - 24.0, clampf(_face.size.y - text_h, 90.0, 140.0))
	draw_tile(_face, tile, Color(def.colour.lerp(Ui.PANEL, 0.62), alpha))
	if UnitPicture.draw_bust(_face, tile, def, alpha):
		UnitArt.badge(_face, tile.position + Vector2(26.0, 26.0), 20.0, def, alpha)
	else:
		var r: float = minf(tile.size.x * 0.24, tile.size.y * 0.38)
		UnitArt.draw(_face, Vector2(w * 0.5, tile.position.y + r * 1.24), r, def, 0, false, alpha)
	for k: int in 3 if owned > 0 else 0:
		var c: Vector2 = Vector2(tile.end.x - 20.0, tile.position.y + 24.0 + k * 26.0)
		_face.draw_circle(c, 9.0, Color(Ui.GOLD if k < owned else Ui.BG, 1.0 if k < owned else 0.6), true, -1.0, true)
	var y: float = tile.end.y + 8.0
	_face.draw_string(font, Vector2(0, y + name_size * 0.9), def.title, HORIZONTAL_ALIGNMENT_CENTER, w, name_size, Color(Ui.TEXT, 0.7 if short else 1.0))
	y += name_size * 1.1
	_face.draw_string(font, Vector2(0, y + role_size * 0.85), role, HORIZONTAL_ALIGNMENT_CENTER, w, role_size, Ui.MUTED)
	var price_y: float = _face.size.y - 30.0
	var pw: float = font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, psize).x
	var cx: float = (w - pw - 48.0) * 0.5
	IconGlyph.draw_icon(_face, "coin", Vector2(cx + 18.0, price_y - psize * 0.33), 20.0, Ui.GOLD)
	_face.draw_string(font, Vector2(cx + 48.0, price_y), price, HORIZONTAL_ALIGNMENT_LEFT, -1, psize, Ui.BAD if short else Ui.GOLD)
	if merges():
		var pulse: float = 0.75 + 0.25 * sin(_time * 5.0)
		var frame: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), Ui.RADIUS)
		frame.border_color = Color(Ui.GOLD, pulse)
		frame.set_border_width_all(8)
		_face.draw_style_box(frame, Rect2(Vector2.ZERO, _face.size))
		var tag_size: int = fit(font, Strings.MERGE_TAG, w - 80.0, 34)
		var tw: float = font.get_string_size(Strings.MERGE_TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x + 36.0
		_face.draw_style_box(Ui.box(Ui.GOLD, 22), Rect2((w - tw) * 0.5, -20.0, tw, 44.0))
		_face.draw_string(font, Vector2((w - tw) * 0.5, 2.0 + tag_size * 0.35), Strings.MERGE_TAG, HORIZONTAL_ALIGNMENT_CENTER, tw, tag_size, Ui.ON_ACCENT)


static func draw_tile(ci: CanvasItem, rect: Rect2, col: Color) -> void:
	ci.draw_style_box(Ui.box(col, Ui.RADIUS - 10), rect)


## Largest font size up to start at which text fits width.
static func fit(font: Font, text: String, width: float, start: int) -> int:
	var s: int = start
	while s > 20 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:
		s -= 2
	return s
