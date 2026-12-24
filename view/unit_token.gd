class_name UnitToken
extends Control
## One unit inside a Control, for the inspect card, Help and the unit list: its bust in a tile
## with a team-coloured edge, the role badge and its stars. Without a picture, the token.

var def: UnitDef
var star: int = 1
var enemy: bool = false
var dim: bool = false


func _init(unit: UnitDef = null, unit_star: int = 1, is_enemy: bool = false, side: float = 120.0) -> void:
	def = unit
	star = unit_star
	enemy = is_enemy
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	if def == null:
		return
	var alpha: float = 0.45 if dim else 1.0
	var side: float = minf(size.x, size.y)
	if UnitPicture.texture(def) == null:
		UnitArt.draw(self, size * 0.5 - Vector2(0, side * 0.05), side * 0.34, def, star, enemy, alpha)
		return
	var tile: Rect2 = Rect2((size - Vector2(side, side)) * 0.5 + Vector2(side * 0.06, 0), Vector2(side, side) * 0.88)
	var back: StyleBoxFlat = Ui.box(Color(def.colour.lerp(Ui.PANEL, 0.62), alpha), int(side * 0.16))
	back.border_color = Color(Ui.ENEMY if enemy else Ui.ALLY, alpha)
	back.set_border_width_all(int(maxf(side * 0.035, 3.0)))
	draw_style_box(back, tile)
	UnitPicture.draw_bust(self, tile.grow(-side * 0.035), def, alpha)
	UnitArt.badge(self, tile.position + Vector2(side, side) * 0.13, side * 0.105, def, alpha)
	UnitArt.stars(self, Vector2(size.x * 0.5, tile.end.y + side * 0.01), side * 0.075, star, alpha)
