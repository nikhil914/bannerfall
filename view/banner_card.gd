class_name BannerCard
extends Button
## A banner offer: tall flag in the banner's colour with the emblems of the roles it helps, its name and effect.

var banner: BannerDef
var _face: Control


func setup(b: BannerDef) -> void:
	banner = b
	theme_type_variation = &"Secondary"
	custom_minimum_size = Vector2(0, 390)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accessibility_name = Strings.RAISE_SPOKEN % [b.title, b.text]
	var box: VBoxContainer = Ui.vbox(8)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 24
	box.offset_right = -24
	box.offset_top = 20
	box.offset_bottom = -20
	_face = Control.new()
	_face.custom_minimum_size = Vector2(0, 150)
	_face.draw.connect(_draw_flag)
	box.add_child(_face)
	box.add_child(Ui.label(b.title, Ui.FONT, Ui.TEXT))
	var effect: Label = Ui.label(b.text, Ui.FONT_CAPTION, Ui.MUTED)
	effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(effect)
	Ui.ignore_mouse(box)
	add_child(box)


func _draw_flag() -> void:
	var w: float = _face.size.x
	var h: float = _face.size.y
	var fw: float = minf(h * 1.35, w - 30.0)
	var left: float = (w - fw) * 0.5
	_face.draw_line(Vector2(left - 6, -4), Vector2(left - 6, h + 6), Ui.GOLD.darkened(0.3), 10.0, true)
	BannerArt.draw(_face, Rect2(left, 2, fw, h), banner)
	if banner.roles.size() > 3:
		_face.draw_string(get_theme_default_font(), Vector2(left, h * 0.72), "+%d" % (banner.roles.size() - 3), HORIZONTAL_ALIGNMENT_CENTER, fw, 32, UnitArt.ink_on(banner.colour))
