class_name Ui
extends RefCounted
## Design tokens, theme and widget helpers shared by every screen.
## The canvas is 1080 px wide and phones are about 360 dp wide, so 1 dp = 3 px.

const DP: float = 3.0
const MIN_TOUCH: int = 144

const BG: Color = Color("#161925")
const PANEL: Color = Color("#222738")
const PANEL_HI: Color = Color("#2f3650")
const OUTLINE: Color = Color("#48506e")
const TEXT: Color = Color("#f2f2f6")
const MUTED: Color = Color("#a9afc4")
const GOOD: Color = Color("#5fd38a")
const BAD: Color = Color("#f07070")
const GOLD: Color = Color("#ffcc4d")
const ALLY: Color = Color("#6e9fd8")
const ENEMY: Color = Color("#e0605a")
const ON_ACCENT: Color = Color("#161925")
const DISABLED: Color = Color("#3a415a")
const SCRIM: Color = Color(0.03, 0.04, 0.07, 0.72)
const ENEMY_PLATE: Color = Color("#3a2433")
const BENCH_PLATE: Color = Color("#1c2030")

const FONT_CAPTION: int = 36
const FONT_SMALL: int = 42
const FONT: int = 45
const FONT_TITLE: int = 54
const FONT_BIG: int = 72
const FONT_HUGE: int = 110
const BUTTON_H: int = MIN_TOUCH
## Main action at the bottom of the war screen.
const ACTION_H: int = 168
## Darker lip under filled buttons, so they read as something to press.
const LIP: int = 10
const RADIUS: int = 42
const RADIUS_SMALL: int = 24
const RADIUS_SHEET: int = 72
const GAP: int = 24
const PAD: int = 48

const FAST: float = 0.12
const BASE: float = 0.22
const SLOW: float = 0.4

static var _font: FontVariation

const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.3]


## Safe insets in canvas px (left, top, right, bottom). Set to try a cutout on a desktop.
static var safe_override: Vector4 = Vector4(-1, -1, -1, -1)


## Space that cutouts, rounded corners and system bars take from each edge, in canvas px.
static func safe_insets(canvas: Vector2) -> Vector4:
	if safe_override.x >= 0.0:
		return safe_override
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	return insets_from(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), canvas)


static func insets_from(safe: Rect2i, window: Vector2i, canvas: Vector2) -> Vector4:
	if window.x <= 0 or window.y <= 0 or not safe.has_area():
		return Vector4.ZERO
	var k: Vector2 = canvas / Vector2(window)
	return Vector4(
		maxf(0.0, safe.position.x * k.x), maxf(0.0, safe.position.y * k.y),
		maxf(0.0, (window.x - safe.end.x) * k.x), maxf(0.0, (window.y - safe.end.y) * k.y))


static func text_scale() -> float:
	var i: int = clampi(int(Save.get_value("text_scale", 0)), 0, TEXT_SCALES.size() - 1)
	return TEXT_SCALES[i]


## Font size in px after the Text size setting.
static func fs(px: int) -> int:
	return int(round(px * text_scale()))


static func reduce_motion() -> bool:
	var v: Variant = Save.get_value("reduce_motion", null)
	if v == null:
		return DisplayServer.accessibility_should_reduce_animation()
	return bool(v)


## Contrast ratio between two colours, as defined by WCAG.
static func contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## The app font at a sturdier weight; the file's own default is hairline thin.
static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = load("res://kit/Fredoka.ttf")
		_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 560}
	return _font


static func theme(accent: Color) -> Theme:
	var t: Theme = Theme.new()
	t.default_font = font()
	t.default_font_size = fs(FONT)
	t.set_color("font_color", "Label", TEXT)
	_button_styles(t, "Button", accent, ON_ACCENT)
	t.set_type_variation("Secondary", "Button")
	_button_styles(t, "Secondary", PANEL_HI, TEXT)
	t.set_type_variation("Team", "Button")
	_button_styles(t, "Team", ALLY, ON_ACCENT)
	t.set_type_variation("Quiet", "Button")
	_button_styles(t, "Quiet", Color(0, 0, 0, 0), TEXT)
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	return t


static func _button_styles(t: Theme, type: String, fill: Color, ink: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = box(fill)
		if fill.a > 0.0 and state != "focus":
			sb.border_color = PANEL if state == "disabled" else fill.darkened(0.3)
			sb.border_width_bottom = LIP
			sb.content_margin_bottom += LIP
		match state:
			"pressed":
				sb.bg_color = fill.darkened(0.12) if fill.a > 0.0 else Color(1, 1, 1, 0.08)
				if fill.a > 0.0:
					# The face sinks onto its lip.
					sb.border_width_bottom = 2
					sb.expand_margin_top = -LIP * 0.6
					sb.content_margin_top += LIP * 0.6
			"hover":
				sb.bg_color = fill.lightened(0.08) if fill.a > 0.0 else Color(1, 1, 1, 0.05)
			"disabled":
				sb.bg_color = DISABLED if fill.a > 0.0 else Color(0, 0, 0, 0)
				sb.border_color = DISABLED.darkened(0.2)
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
				sb.border_color = TEXT
				sb.set_border_width_all(6)
		t.set_stylebox(state, type, sb)
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, type, ink)
	t.set_color("font_disabled_color", type, MUTED)


static func box(color: Color, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = PAD * 0.75
	sb.content_margin_right = PAD * 0.75
	sb.content_margin_top = PAD * 0.35
	sb.content_margin_bottom = PAD * 0.35
	return sb


## kind: "" for the primary accent button, "Secondary" or "Quiet".
static func button(text: String, on_press: Callable, min_w: float = 0.0, kind: String = "") -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, BUTTON_H)
	b.add_theme_font_size_override("font_size", fs(FONT))
	if kind != "":
		b.theme_type_variation = StringName(kind)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


## Large button of the bottom bar: icon, text and an optional price with a coin.
static func action_button(icon: String, text: String, on_press: Callable, kind: String = "", price: String = "", enabled: bool = true) -> Button:
	var b: Button = button("", on_press, 0.0, kind)
	b.custom_minimum_size = Vector2(0, ACTION_H)
	b.accessibility_name = text
	b.disabled = not enabled
	var ink: Color = ON_ACCENT if enabled else MUTED
	if kind == "Secondary":
		ink = TEXT if enabled else MUTED
	var row: HBoxContainer = hbox(int(GAP * 0.6))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -LIP
	var parts: Array = [[icon, ink]]
	if price != "":
		parts.append(["coin", ink])
	for k: int in parts.size():
		var g: IconGlyph = IconGlyph.new()
		g.icon = str(parts[k][0])
		g.color = parts[k][1]
		g.fill = 0.46
		var side: float = 64.0 if k == 0 else 52.0
		g.custom_minimum_size = Vector2(side, side)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(g)
		var l: Label = label(text if k == 0 else price, FONT_TITLE if kind == "" else FONT, ink)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(l)
	ignore_mouse(row)
	b.add_child(row)
	return b


## Square button with a drawn icon; spoken is its name for screen readers.
static func icon_button(icon: String, spoken: String, on_press: Callable, kind: String = "Quiet") -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(MIN_TOUCH, MIN_TOUCH)
	b.theme_type_variation = StringName(kind)
	b.accessibility_name = spoken
	b.tooltip_text = spoken
	var glyph: IconGlyph = IconGlyph.new()
	glyph.icon = icon
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(glyph)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		on_press.call())
	return b


static func label(text: String, size: int = FONT, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	return l


static func panel(color: Color = PANEL, radius: int = RADIUS) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius))
	return p


static func vbox(gap: int = GAP) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap: int = GAP) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func margin(child: Control, pad: int = PAD) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func spacer() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func gap_box(px: int) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func stars(n: int, size: float = 56.0, of: int = 3) -> StarRow:
	var row: StarRow = StarRow.new()
	row.filled = n
	row.total = of
	row.star_size = size
	row.custom_minimum_size = Vector2(size * of * 1.15, size)
	row.accessibility_name = Strings.STARS_SPOKEN % [n, of]
	return row


static func ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in node.get_children():
		ignore_mouse(c)


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
