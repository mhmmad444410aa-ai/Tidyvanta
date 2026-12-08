extends SceneTree
const Board = preload("res://scripts/board.gd")
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var f := FileAccess.open("res://data/levels.json",FileAccess.READ)
	var levels: Array = JSON.parse_string(f.get_as_text())
	check(levels.size()==12,"Expected 12 levels")
	for level in levels:
		var b := Board.new(level)
		check(not b.put(0,Vector2i(-1,0),false),"Negative position accepted")
		check(not b.put(0,Vector2i(int(level.w),0),false),"Out of bounds accepted")
		for p in level.solution:
			check(b.put(int(p.id),Vector2i(int(p.x),int(p.y)),p.rot),"Invalid witness at level %s" % str(level.id))
		check(b.complete(),"Incomplete witness")
		b.placed.clear()
		check(b.solve(),"Solver failed for level %s" % str(level.id))
		check(b.complete(),"Solver incomplete")
		var first: Dictionary = b.placed[0]
		check(b.put(0,first.pos,first.rot),"Moving onto same footprint failed")
		check(not b.put(1,first.pos,false),"Overlap accepted")
	print("Godot board checks: %d failures" % failures)
	quit(1 if failures else 0)
