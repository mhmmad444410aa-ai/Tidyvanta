extends SceneTree
const Library = preload("res://scripts/asset_library.gd")
const KINDS = ["spoon","fork","knife","whisk","bowl","cup","juice","milk","jar","fruit","cheese","box","shirt","towel","shoe","hat","bag"]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var library := Library.new()
	var failures := 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/premium/items"))
	for kind in KINDS:
		var view := SubViewport.new()
		view.size = Vector2i(256,256)
		view.own_world_3d = true
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var holder := Node3D.new()
		view.add_child(holder)
		var fitted := library.attach(kind,holder,Vector2(1.8,1.8),1.45)
		if fitted == null:
			push_error("Cannot render icon "+kind)
			failures += 1
			view.queue_free()
			continue
		var camera := Camera3D.new()
		view.add_child(camera)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 2.75
		camera.position = Vector3(2.5,4.8,3.3)
		camera.look_at(Vector3(0,0.48,0))
		camera.make_current()
		var key := DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees = Vector3(-45,-25,0)
		key.light_energy = 0.58
		var fill := DirectionalLight3D.new()
		view.add_child(fill)
		fill.rotation_degrees = Vector3(-50,145,0)
		fill.light_energy = 0.28
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("fff0db")
		e.ambient_light_energy = 0.39
		env.environment = e
		view.add_child(env)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		if image == null or image.is_empty():
			failures += 1
		else:
			var used := image.get_used_rect()
			if used.size.x<10 or used.size.y<10 or used.size.x>=256 or used.size.y>=256:
				push_error("Invalid transparent model render "+kind+" "+str(used))
				failures += 1
			else:
				var crop := image.get_region(used)
				var ratio := 232.0/float(maxi(used.size.x,used.size.y))
				crop.resize(maxi(1,int(used.size.x*ratio)),maxi(1,int(used.size.y*ratio)),Image.INTERPOLATE_LANCZOS)
				crop.convert(Image.FORMAT_RGBA8)
				var icon := Image.create(256,256,false,Image.FORMAT_RGBA8)
				icon.fill(Color.TRANSPARENT)
				icon.blit_rect(crop,Rect2i(Vector2i.ZERO,crop.get_size()),(Vector2i(256,256)-crop.get_size())/2)
				if icon.save_png("res://assets/premium/items/"+kind+".png")!=OK:
					failures += 1
		view.queue_free()
		await process_frame
	print("Rendered real model item icons: %d/%d" % [KINDS.size()-failures,KINDS.size()])
	quit(1 if failures else 0)
