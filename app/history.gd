class_name History
extends RefCounted
## The last 20 finished wars with their seeds, newest first, so any of them can be replayed.

const MAX: int = 20


static func add(list: Variant, entry: Dictionary) -> Array:
	var out: Array = [entry.duplicate()]
	if list is Array:
		for e: Variant in list:
			if out.size() >= MAX:
				break
			if e is Dictionary:
				out.append(e)
	return out
