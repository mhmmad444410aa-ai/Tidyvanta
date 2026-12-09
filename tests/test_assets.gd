extends SceneTree
const AssetLibrary = preload("res://scripts/asset_library.gd")
func _initialize() -> void:
	var library := AssetLibrary.new()
	if library.paths.size() != 23:
		push_error("Expected all 23 model mappings")
		quit(1)
		return
	var host := Node3D.new()
	var count := 0
	for kind in library.paths:
		var model := library.attach(kind,host,Vector2(2,2),2)
		if model == null:
			push_error("Unusable model: "+str(kind))
		else:
			count += 1
	print("External asset geometry verified: %d/%d" % [count,library.paths.size()])
	host.free()
	quit(0 if count==library.paths.size() else 1)
