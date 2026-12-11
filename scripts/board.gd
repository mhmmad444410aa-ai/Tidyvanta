extends RefCounted
var level: Dictionary
var placed: Dictionary = {}

func _init(data: Dictionary) -> void:
	level = data

func size_of(id: int, rotated: bool) -> Vector2i:
	var item: Dictionary = level.items[id]
	return Vector2i(int(item.h), int(item.w)) if rotated else Vector2i(int(item.w), int(item.h))

func accepts(id: int, pos: Vector2i, rotated: bool) -> bool:
	if id < 0 or id >= level.items.size():
		return false
	var sz := size_of(id, rotated)
	if pos.x < 0 or pos.y < 0 or pos.x + sz.x > int(level.w) or pos.y + sz.y > int(level.h):
		return false
	var item: Dictionary = level.items[id]
	for y in range(pos.y, pos.y + sz.y):
		for x in range(pos.x, pos.x + sz.x):
			var zone: String = level.zones[y][x]
			if zone != "." and zone != item.zone:
				return false
	for other in placed:
		if other == id:
			continue
		var p: Dictionary = placed[other]
		if Rect2i(pos, sz).intersects(Rect2i(p.pos, size_of(other, p.rot))):
			return false
	return true

func put(id: int, pos: Vector2i, rotated: bool) -> bool:
	if not accepts(id, pos, rotated):
		return false
	placed[id] = {"pos":pos,"rot":rotated}
	return true

func complete() -> bool:
	return placed.size() == level.items.size()

func solve() -> bool:
	var remaining: Array[int] = []
	for i in range(level.items.size()):
		if not placed.has(i):
			remaining.append(i)
	return _search(remaining)

# Minimum remaining values: choose the piece with the fewest legal positions.
# This avoids expensive blind searches in densely packed puzzles.
func _search(remaining: Array[int]) -> bool:
	if remaining.is_empty():
		return true
	var best_id := -1
	var best: Array[Dictionary] = []
	for id in remaining:
		var options: Array[Dictionary] = []
		for rot in [false,true]:
			if rot and size_of(id,false)==size_of(id,true): continue
			for y in range(int(level.h)):
				for x in range(int(level.w)):
					var p := Vector2i(x,y)
					if accepts(id,p,rot): options.append({"pos":p,"rot":rot})
		if options.is_empty(): return false
		if best_id<0 or options.size()<best.size():
			best_id = id
			best = options
	var rest := remaining.duplicate()
	rest.erase(best_id)
	for option in best:
		placed[best_id] = option
		if _search(rest): return true
		placed.erase(best_id)
	return false
