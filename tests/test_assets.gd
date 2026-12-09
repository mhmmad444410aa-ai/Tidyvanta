extends SceneTree
const AssetLibrary = preload("res://scripts/asset_library.gd")
func _initialize() -> void:
	var library := AssetLibrary.new()
	if library.paths.size() < 7:
		push_error("Missing licensed models")
		quit(1)
		return
	var host := Node3D.new()
	root.add_child.call_deferred(host)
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
