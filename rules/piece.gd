class_name Piece
extends RefCounted

var def: UnitDef
var star: int = 1


func _init(d: UnitDef, s: int = 1) -> void:
	def = d
	star = s


func copies() -> int:
	return int(pow(3, star - 1))


func value() -> int:
	return def.cost * copies()
