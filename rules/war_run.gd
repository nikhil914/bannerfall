class_name WarRun
extends RefCounted
## Shop, field, bench, rounds, lives and banners for one run.

enum Phase { SHOP, BANNER, WON, LOST }

var war: WarDef
var seed: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var phase: Phase = Phase.SHOP
var round: int = 1
var lives: int = 0
var gold: int = 0
## Field slots first (cols * rows), then the bench.
var slots: Array = []
var shop: Array[UnitDef] = []
var banners: Array[BannerDef] = []
var banner_offers: Array[BannerDef] = []
var wins: int = 0


func _init(war_def: WarDef, run_seed: int) -> void:
	war = war_def
	seed = run_seed
	rng.seed = run_seed
	lives = war.lives
	gold = war.gold_per_round
	slots.resize(field_size() + war.bench)
	roll_shop()


func field_size() -> int:
	return war.cols * war.rows


func is_field(i: int) -> bool:
	return i < field_size()


func field() -> Array:
	return slots.slice(0, field_size())


func field_count() -> int:
	var n: int = 0
	for p: Variant in field():
		if p != null:
			n += 1
	return n


func _pool(for_round: int) -> Array[UnitDef]:
	var pool: Array[UnitDef] = []
	for u: UnitDef in war.units:
		if u.min_round <= for_round:
			pool.append(u)
	return pool


func roll_shop() -> void:
	shop.clear()
	var pool: Array[UnitDef] = _pool(round)
	for i: int in war.shop_size:
		shop.append(pool[rng.randi_range(0, pool.size() - 1)])


func reroll() -> bool:
	if phase != Phase.SHOP or gold < war.reroll_cost:
		return false
	gold -= war.reroll_cost
	roll_shop()
	return true


## Buys a shop unit onto the bench (or field if the bench is full). Returns its final slot or -1.
func buy(i: int) -> int:
	if phase != Phase.SHOP or i < 0 or i >= shop.size():
		return -1
	var u: UnitDef = shop[i]
	if gold < u.cost:
		return -1
	var slot: int = _free_slot()
	if slot < 0 and _count(u, 1) < 2:
		return -1
	gold -= u.cost
	shop.remove_at(i)
	if slot < 0:
		slot = _find(u, 1)[0]
		slots[slot] = null
		var merged: int = _merge_from(slot, u)
		return merged
	slots[slot] = Piece.new(u)
	return merge(u, slot)


func _free_slot() -> int:
	for i: int in range(field_size(), slots.size()):
		if slots[i] == null:
			return i
	for i: int in field_size():
		if slots[i] == null:
			return i
	return -1


func _find(u: UnitDef, star: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in slots.size():
		var p: Piece = slots[i]
		if p != null and p.def == u and p.star == star:
			out.append(i)
	return out


func _count(u: UnitDef, star: int) -> int:
	return _find(u, star).size()


## Used when the bench is full: two copies on the board plus the one just bought make a star 2.
func _merge_from(freed: int, u: UnitDef) -> int:
	var others: Array[int] = _find(u, 1)
	var keep: int = mini(freed, others[0])
	slots[others[0]] = null
	slots[keep] = Piece.new(u, 2)
	return merge(u, keep)


## Merges three copies of the same unit and star into one of the next star. Returns where the result sits.
func merge(u: UnitDef, at: int) -> int:
	var where: int = at
	for star: int in [1, 2]:
		var found: Array[int] = _find(u, star)
		if found.size() < 3:
			continue
		var keep: int = found[0]
		for k: int in range(1, 3):
			slots[found[k]] = null
		slots[keep] = Piece.new(u, star + 1)
		where = keep
	return where


func sell(i: int) -> bool:
	if phase != Phase.SHOP or i < 0 or i >= slots.size() or slots[i] == null:
		return false
	gold += (slots[i] as Piece).value()
	slots[i] = null
	return true


func move(a: int, b: int) -> bool:
	if phase != Phase.SHOP or a == b or a < 0 or b < 0 or a >= slots.size() or b >= slots.size():
		return false
	var t: Variant = slots[a]
	slots[a] = slots[b]
	slots[b] = t
	return true


func enemy_for_round(r: int) -> Array:
	var erng: RandomNumberGenerator = RandomNumberGenerator.new()
	erng.seed = hash([seed, r])
	var budget: int = war.budgets[mini(r - 1, war.budgets.size() - 1)]
	var pool: Array[UnitDef] = _pool(r)
	var out: Array = []
	out.resize(field_size())
	var cheapest: int = 1 << 30
	for u: UnitDef in pool:
		cheapest = mini(cheapest, u.cost)
	while budget >= cheapest:
		var u: UnitDef = pool[erng.randi_range(0, pool.size() - 1)]
		var star: int = 1
		if r >= war.enemy_star_from_round and budget >= u.cost * 3 and erng.randf() < war.enemy_star_chance:
			star = 2
			if r >= war.enemy_star3_from_round and budget >= u.cost * 9 and erng.randf() < war.enemy_star_chance:
				star = 3
		var price: int = Piece.new(u, star).value()
		if price > budget:
			continue
		var slot: int = _enemy_slot(out, u, erng)
		if slot < 0:
			break
		budget -= price
		out[slot] = Piece.new(u, star)
	return out


func _enemy_slot(out: Array, u: UnitDef, erng: RandomNumberGenerator) -> int:
	var rows: Array[int] = [0, 1]
	if not u.front:
		rows.reverse()
	for r: int in rows:
		var free: Array[int] = []
		for c: int in war.cols:
			if out[r * war.cols + c] == null:
				free.append(r * war.cols + c)
		if not free.is_empty():
			return free[erng.randi_range(0, free.size() - 1)]
	return -1


func start_battle() -> Battle:
	return Battle.new(war, field(), enemy_for_round(round), banners)


func finish_battle(result: Battle.Result) -> void:
	if result == Battle.Result.WIN:
		wins += 1
	else:
		lives -= 1
	if lives <= 0:
		phase = Phase.LOST
		return
	if round >= war.rounds:
		phase = Phase.WON
		return
	var banner_now: bool = war.banner_rounds.has(round)
	round += 1
	gold = mini(gold, war.gold_carry_cap) + war.gold_per_round
	roll_shop()
	if banner_now:
		_offer_banners()


func _offer_banners() -> void:
	var pool: Array[BannerDef] = []
	for b: BannerDef in war.banners:
		if not banners.has(b):
			pool.append(b)
	banner_offers.clear()
	for i: int in mini(war.banner_offer, pool.size()):
		var k: int = rng.randi_range(0, pool.size() - 1)
		banner_offers.append(pool[k])
		pool.remove_at(k)
	if not banner_offers.is_empty():
		phase = Phase.BANNER


func choose_banner(i: int) -> bool:
	if phase != Phase.BANNER or i < 0 or i >= banner_offers.size():
		return false
	banners.append(banner_offers[i])
	banner_offers.clear()
	phase = Phase.SHOP
	return true


func stars() -> int:
	return clampi(lives, 1, 3) if phase == Phase.WON else 0
