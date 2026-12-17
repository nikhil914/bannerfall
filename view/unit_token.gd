class_name UnitToken
extends Control
## One unit token drawn inside a Control, for cards, the inspect card and Help.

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


func _draw() -> void:
	if def == null:
		return
	var r: float = minf(size.x, size.y) * 0.34
	UnitArt.draw(self, size * 0.5 - Vector2(0, r * 0.15), r, def, star, enemy, 0.45 if dim else 1.0)
