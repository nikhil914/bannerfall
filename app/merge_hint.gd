class_name MergeHint
extends RefCounted
## Tells the view which shop units would finish a merge. Reads the run, never changes it.


## Places holding a 1 star copy of the unit.
static func copies(run: WarRun, def: UnitDef) -> Array[int]:
	var out: Array[int] = []
	for i: int in run.slots.size():
		var p: Piece = run.slots[i]
		if p != null and p.def == def and p.star == 1:
			out.append(i)
	return out


## True when hiring one more of the unit merges three.
static func completes(run: WarRun, def: UnitDef) -> bool:
	return copies(run, def).size() >= 2


## Places of every unit that a shop card would merge right now, if there is gold for it.
static func ready_slots(run: WarRun) -> Array[int]:
	var out: Array[int] = []
	for u: UnitDef in run.shop:
		if u.cost > run.gold or not completes(run, u):
			continue
		for i: int in copies(run, u):
			if not out.has(i):
				out.append(i)
	return out
