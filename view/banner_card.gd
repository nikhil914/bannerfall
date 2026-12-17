class_name BannerCard
extends Button
## A banner offer: tall flag in the banner's colour with the emblems of the roles it helps, its name and effect.

var banner: BannerDef
var _face: Control


func setup(b: BannerDef) -> void:
	banner = b
	theme_type_variation = &"Secondary"
	custom_minimum_size = Vector2(0, 360)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accessibility_name = Strings.RAISE_SPOKEN % [b.title, b.text]
	var box: VBoxContainer = Ui.vbox(8)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 24
	box.offset_right = -24
	box.offset_top = 20
	box.offset_bottom = -20
	_face = Control.new()
	_face.custom_minimum_size = Vector2(0, 130)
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
	var left: float = w * 0.5 - h * 0.55
	var right: float = w * 0.5 + h * 0.55
	_face.draw_line(Vector2(left - 8, 0), Vector2(left - 8, h), Ui.GOLD.darkened(0.3), 8.0, true)
	var flag: PackedVector2Array = PackedVector2Array([Vector2(left, 4), Vector2(right, 4), Vector2(right, h), Vector2(w * 0.5, h * 0.75), Vector2(left, h)])
	_face.draw_colored_polygon(flag, banner.colour)
	var roles: PackedInt32Array = banner.roles
	var n: int = mini(roles.size(), 3)
	var er: float = minf(h * 0.15, (right - left) / (n * 3.2 + 0.4))
	for i: int in n:
		var c: Vector2 = Vector2(w * 0.5 + (i - (n - 1) * 0.5) * er * 3.2, h * 0.36)
		UnitArt.emblem(_face, roles[i] as UnitDef.Role, c, er, UnitArt.INK)
	if roles.size() > 3:
		_face.draw_string(get_theme_default_font(), Vector2(left, h * 0.66), "+%d" % (roles.size() - 3), HORIZONTAL_ALIGNMENT_CENTER, right - left, Ui.fs(Ui.FONT_CAPTION), UnitArt.INK)
