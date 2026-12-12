class_name WarDef
extends Resource

@export var rounds: int = 10
@export var lives: int = 3
@export var gold_per_round: int = 10
@export var gold_carry_cap: int = 5
@export var reroll_cost: int = 1
@export var shop_size: int = 4
@export var cols: int = 4
@export var rows: int = 2
@export var bench: int = 4
@export var star_mult: float = 1.8
@export var step: float = 0.05
@export var time_cap: float = 45.0
@export var splash_share: float = 0.5
@export var pierce_share: float = 0.6
@export var banner_rounds: PackedInt32Array = PackedInt32Array([3, 6])
@export var banner_offer: int = 2
## Enemy gold to spend per round.
@export var budgets: PackedInt32Array = PackedInt32Array()
@export var enemy_star_from_round: int = 3
@export var enemy_star3_from_round: int = 8
@export var enemy_star_chance: float = 0.5
@export var units: Array[UnitDef] = []
@export var banners: Array[BannerDef] = []
