class_name Battle
extends RefCounted
## Deterministic fixed-step fight between two fields. Row 0 is the front row.
## A unit reaches an enemy when its row plus the enemy's row plus one is within its reach.
## When a side's front row is empty, its back row counts as the front.

enum Result { RUNNING, WIN, LOSS, DRAW }


class Fighter:
	extends RefCounted
	var side: int = 0
	var col: int = 0
	var row: int = 0
	var def: UnitDef
	var star: int = 1
	var hp: float = 0.0
	var max_hp: float = 0.0
	var attack: float = 0.0
	var cooldown: float = 1.0
	var timer: float = 0.0
	var reach: int = 1
	var alive: bool = true


var war: WarDef
var fighters: Array[Fighter] = []
var time: float = 0.0
var result: Result = Result.RUNNING
## Events of the last step: {"from": Fighter, "to": Fighter, "amount": float, "heal": bool}
var events: Array[Dictionary] = []
var _tick: int = 0


func _init(war_def: WarDef, player: Array, enemy: Array, banners: Array[BannerDef]) -> void:
	war = war_def
	_add_side(0, player, banners)
	_add_side(1, enemy, [] as Array[BannerDef])
	_check_end()


func _add_side(side: int, slots: Array, banners: Array[BannerDef]) -> void:
	for i: int in slots.size():
		var p: Piece = slots[i]
		if p == null:
			continue
		var f: Fighter = Fighter.new()
		f.side = side
		f.col = i % war.cols
		f.row = i / war.cols
		f.def = p.def
		f.star = p.star
		var scale: float = pow(war.star_mult, p.star - 1)
		f.max_hp = p.def.hp * scale
		f.attack = p.def.attack * scale
		f.cooldown = p.def.cooldown
		f.reach = p.def.reach
		for b: BannerDef in banners:
			if b.roles.has(p.def.role):
				f.max_hp *= b.hp_mult
				f.attack *= b.attack_mult
				f.reach += b.reach_bonus
				f.cooldown /= b.speed_mult
		f.hp = f.max_hp
		f.timer = f.cooldown * 0.5
		fighters.append(f)


func alive_count(side: int) -> int:
	var n: int = 0
	for f: Fighter in fighters:
		if f.alive and f.side == side:
			n += 1
	return n


func _front_alive(side: int) -> bool:
	for f: Fighter in fighters:
		if f.alive and f.side == side and f.row == 0:
			return true
	return false


func eff_row(f: Fighter) -> int:
	return 0 if f.row > 0 and not _front_alive(f.side) else f.row


func can_reach(a: Fighter, b: Fighter) -> bool:
	return eff_row(a) + eff_row(b) + 1 <= a.reach


func pick_target(a: Fighter) -> Fighter:
	var best: Fighter = null
	var best_key: int = 1 << 30
	for b: Fighter in fighters:
		if not b.alive or b.side == a.side or not can_reach(a, b):
			continue
		var row_key: int = eff_row(b)
		if a.def.role == UnitDef.Role.ASSASSIN:
			row_key = war.rows - row_key
		var key: int = row_key * 1000 + absi(b.col - a.col) * 10 + b.col
		if key < best_key:
			best_key = key
			best = b
	return best


func pick_heal(a: Fighter) -> Fighter:
	var best: Fighter = null
	var best_ratio: float = 1.0
	for b: Fighter in fighters:
		if b.alive and b.side == a.side and b.hp / b.max_hp < best_ratio:
			best_ratio = b.hp / b.max_hp
			best = b
	return best


func step() -> void:
	if result != Result.RUNNING:
		return
	events.clear()
	time += war.step
	_tick += 1
	var order: Array[Fighter] = fighters.duplicate()
	if _tick % 2 == 0:
		order.reverse()
	for f: Fighter in order:
		if not f.alive:
			continue
		f.timer -= war.step
		if f.timer > 0.0:
			continue
		if f.def.role == UnitDef.Role.HEALER:
			var h: Fighter = pick_heal(f)
			if h != null:
				var amount: float = minf(f.attack, h.max_hp - h.hp)
				h.hp += amount
				events.append({"from": f, "to": h, "amount": amount, "heal": true})
				f.timer = f.cooldown
				continue
		var t: Fighter = pick_target(f)
		if t == null:
			f.timer = 0.0
			continue
		_hit(f, t, f.attack)
		if f.def.role == UnitDef.Role.SPLASH:
			for o: Fighter in fighters:
				if o.alive and o != t and o.side == t.side and o.row == t.row and absi(o.col - t.col) == 1:
					_hit(f, o, f.attack * war.splash_share)
		elif f.def.role == UnitDef.Role.PIERCE:
			for o: Fighter in fighters:
				if o.alive and o.side == t.side and o.col == t.col and o.row == t.row + 1:
					_hit(f, o, f.attack * war.pierce_share)
		f.timer = f.cooldown
	_check_end()


func _hit(from: Fighter, to: Fighter, amount: float) -> void:
	to.hp -= amount
	if to.hp <= 0.0:
		to.hp = 0.0
		to.alive = false
	events.append({"from": from, "to": to, "amount": amount, "heal": false})


func _check_end() -> void:
	var mine: int = alive_count(0)
	var theirs: int = alive_count(1)
	if mine == 0 and theirs == 0:
		result = Result.DRAW
	elif theirs == 0:
		result = Result.WIN
	elif mine == 0:
		result = Result.LOSS
	elif time >= war.time_cap:
		result = Result.DRAW


func run_to_end() -> Result:
	while result == Result.RUNNING:
		step()
	return result
