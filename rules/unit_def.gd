class_name UnitDef
extends Resource

enum Role { TANK, RANGED, SPLASH, HEALER, ASSASSIN, PIERCE }

@export var id: String = ""
@export var title: String = ""
@export var role: Role = Role.TANK
@export var colour: Color = Color.WHITE
@export var cost: int = 3
@export var hp: float = 100.0
@export var attack: float = 10.0
## Reach in rows: 1 front to front, 2 back to front, 3 anywhere.
@export var reach: int = 1
@export var cooldown: float = 1.0
@export var min_round: int = 1
@export var front: bool = true
