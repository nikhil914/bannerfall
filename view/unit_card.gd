class_name UnitCard
extends Button
## A shop card: unit token, name, role and price. Short of gold, it dims and says how much more is needed.

const HEIGHT: float = 290.0

var def: UnitDef
var gold: int = 0
var _face: Control
var _pop: float = 0.0


func setup(unit: UnitDef, have_gold: int) -> void:
	def = unit
	gold = have_gold
	theme_type_variation = &"Secondary"
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _face == null:
		_face = Control.new()
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.set_anchors_preset(Control.PRESET_FULL_RECT)
		_face.draw.connect(_draw_face)
		add_child(_face)
	var short: bool = gold < def.cost
	accessibility_name = (Strings.BUY_SHORT_SPOKEN % [def.title, def.cost]) if short else (Strings.BUY_SPOKEN % [def.title, UnitInfo.role_name(def.role), def.cost])
	_face.queue_redraw()


func affordable() -> bool:
	return def != null and gold >= def.cost


func bonk() -> void:
	_pop = 1.0


func _process(delta: float) -> void:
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
	var r: float = minf(w * 0.18, 40.0)
	UnitArt.draw(_face, Vector2(w * 0.5, r * 1.3), r, def, 1, false, alpha)
	var y: float = r * 2.9 + 8.0
	var name_size: int = _fit(font, def.title, w - 24.0, Ui.fs(Ui.FONT_CAPTION))
	_face.draw_string(font, Vector2(0, y + name_size * 0.8), def.title, HORIZONTAL_ALIGNMENT_CENTER, w, name_size, Color(Ui.TEXT, 0.6 if short else 1.0))
	y += name_size * 1.15
	var role: String = UnitInfo.role_name(def.role)
	var role_size: int = _fit(font, role, w - 24.0, Ui.fs(Ui.FONT_CAPTION) - 6)
	_face.draw_string(font, Vector2(0, y + role_size * 0.8), role, HORIZONTAL_ALIGNMENT_CENTER, w, role_size, Ui.MUTED)
	var price_y: float = _face.size.y - 28.0
	var price: String = str(def.cost) if not short else Strings.NEED_GOLD % def.cost
	var psize: int = _fit(font, price, w - 70.0, Ui.fs(Ui.FONT_SMALL))
	var pw: float = font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, psize).x
	var cx: float = (w - pw - 44.0) * 0.5
	IconGlyph.draw_icon(_face, "coin", Vector2(cx + 16.0, price_y - psize * 0.3), 18.0, Ui.GOLD)
	_face.draw_string(font, Vector2(cx + 44.0, price_y), price, HORIZONTAL_ALIGNMENT_LEFT, -1, psize, Ui.BAD if short else Ui.GOLD)


static func _fit(font: Font, text: String, width: float, start: int) -> int:
	var s: int = start
	while s > 20 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:
		s -= 2
	return s
