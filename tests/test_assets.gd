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
	var failed := false
	var curated := 0
	var expected := ["spoon","fork","knife","whisk","bowl","cup","juice","milk","jar","fruit","box","shoe","shirt","towel","bag","hat","cheese"]
	for kind in expected:
		if not str(library.paths.get(kind,"")).contains("/external_curated/"):
			push_error("Missing curated external mapping: "+kind)
			failed = true
		else:
			curated += 1
	for kind in library.paths:
		var model := library.attach(kind,host,Vector2(2,2),2)
		if model == null:
			push_error("Unusable model: "+str(kind))
		else:
			count += 1
			var bounds := library.bounds_of(model)
			if bounds.size.x>2.001 or bounds.size.y>2.001 or bounds.size.z>2.001 or absf(bounds.position.y)>0.002:
				push_error("Model exceeds fitted footprint or floats: "+str(kind))
				failed = true
	var levels_file := FileAccess.open("res://data/levels.json",FileAccess.READ)
	var stages: Array = JSON.parse_string(levels_file.get_as_text())
	var tested := 0
	for stage in stages:
		for item in stage.items:
			for turn in [false,true]:
				var sz := Vector2(float(item.h),float(item.w)) if turn else Vector2(float(item.w),float(item.h))
				var height := 1.02 if str(item.kind) in ["milk","juice","jar","cup","bag","fruit"] else 0.90
				var fitted := library.attach(str(item.kind),host,sz*0.98,height)
				if fitted==null:
					failed = true
					continue
				var b := library.bounds_of(fitted)
				if b.size.x>sz.x+0.001 or b.size.z>sz.y+0.001 or b.size.y>height+0.001 or absf(b.position.y)>0.002:
					push_error("Model outside stage footprint: "+str(item.kind))
					failed = true
				fitted.free()
				tested += 1
	print("Stage footprint and height checks: ",tested)
	print("External asset geometry verified: %d/%d" % [count,library.paths.size()])
	print("Curated CC0 replacements verified: %d/%d" % [curated,expected.size()])
	host.free()
	quit(0 if count==library.paths.size() and not failed else 1)
