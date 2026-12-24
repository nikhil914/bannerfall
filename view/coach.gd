class_name Coach
extends PanelContainer
## One short tip at a time, shown once per tip id. Tapping it hides it for good.

const KEY: String = "tips"

var _label: Label
var _id: String = ""


func _init() -> void:
	add_theme_stylebox_override("panel", _style())
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label = Ui.label("", Ui.FONT_CAPTION + 2, Ui.ON_ACCENT)
	_label.accessibility_live = DisplayServer.LIVE_POLITE
	add_child(_label)
	visible = false
	gui_input.connect(func(e: InputEvent) -> void:
		var mb: InputEventMouseButton = e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			done(_id))


static func _style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = Ui.box(Color("#fff3d9"), Ui.RADIUS)
	sb.border_color = Color("#d9c39a")
	sb.border_width_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 12
	return sb


static func seen(id: String) -> bool:
	return (Save.get_value(KEY, []) as Array).has(id)


static func mark(id: String) -> void:
	var list: Array = (Save.get_value(KEY, []) as Array).duplicate()
	if not list.has(id):
		list.append(id)
		Save.set_value(KEY, list)


func current() -> String:
	return _id


## Shows a tip unless it was already seen. Returns true when it is showing.
func say(id: String, text: String) -> bool:
	if seen(id):
		return false
	if _id == id:
		return true
	_id = id
	_label.text = text
	visible = true
	if not Ui.reduce_motion():
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, Ui.BASE)
	return true


## Marks the tip as seen and hides it if it is the one showing.
func done(id: String) -> void:
	if id == "":
		return
	mark(id)
	if _id == id:
		hide_tip()


func hide_tip() -> void:
	_id = ""
	visible = false
