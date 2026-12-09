extends SceneTree

var failures := 0
var game: Node

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func settle() -> void:
	await process_frame
	await process_frame
	await create_timer(0.15).timeout
	await RenderingServer.frame_post_draw

func collect_buttons(n: Node, buttons: Array[Button]) -> void:
	if n is Button:
		buttons.append(n)
	for child in n.get_children():
		collect_buttons(child,buttons)

func find_button(title: String) -> Button:
	var buttons: Array[Button] = []
	collect_buttons(game.get_node("GameUI"),buttons)
	for b in buttons:
		if b.text == title:
			return b
	check(false,"Missing button: "+title)
	return null

func click_button(b: Button) -> void:
	if b == null: return
	var point := b.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	root.push_input(down,true)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	root.push_input(up,true)
	await settle()

func verify_screen(name: String) -> void:
	var buttons: Array[Button] = []
	collect_buttons(game.get_node("GameUI"),buttons)
	check(not buttons.is_empty(),name+" has no buttons")
	var bounds := root.get_visible_rect()
	for b in buttons:
		check(b.is_visible_in_tree() and b.size.x > 20 and b.size.y > 20,name+" invalid button "+b.text)
		var r := b.get_global_rect()
		check(bounds.grow(2).encloses(r),name+" button outside viewport: "+b.text)
	var img := root.get_texture().get_image()
	check(img != null and not img.is_empty(),name+" screenshot unavailable")
	if img == null or img.is_empty(): return
	var count := 0
	var total := 0
	for y in range(0,img.get_height(),4):
		for x in range(0,img.get_width(),4):
			var c := img.get_pixel(x,y)
			total += 1
			if c.r < 0.24 and c.g > 0.30 and c.g < 0.60 and c.b > 0.22 and c.b < 0.58 and c.g-c.r > 0.13:
				count += 1
	check(count > total*0.005,name+" no visible teal UI pixels")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screenshots"))
	check(img.save_png("res://build/screenshots/"+name+".png")==OK,"Screenshot write failed")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.locale = "en"
	game.show_home()
	await settle()
	verify_screen("home")
	check(game.world.get_child_count()==0 and not game.world.visible,"Home must be fully 2D")
	await click_button(find_button("Drawer"))
	check(find_button("Level 01")!=null,"Room navigation failed")
	await click_button(find_button("Level 01"))
	check(game.mode=="play","Start level button did not navigate")
	if game.mode=="play":
		verify_screen("play")
		check(game.world.visible and game.world.get_child_count()>0,"Gameplay must remain real 3D")
		game.show_hint()
		check(game.selected>=0,"Hint failed")
		var first: Dictionary = game.board.level.solution[0]
		game.select_piece(int(first.id))
		game.rotated = first.rot
		var point3: Vector3 = game.board_origin()+Vector3(float(first.x)+0.5,0.08,float(first.y)+0.5)
		var point: Vector2 = game.cam.unproject_position(point3)
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.position = point
		down.global_position = point
		down.pressed = true
		root.push_input(down,true)
		var up := down.duplicate() as InputEventMouseButton
		up.pressed = false
		root.push_input(up,true)
		await settle()
		check(game.board.placed.has(int(first.id)),"Real board pointer placement failed")
		for witness in game.board.level.solution:
			game.select_piece(int(witness.id))
			game.rotated = witness.rot
			game.place_at(Vector2i(int(witness.x),int(witness.y)))
		await settle()
		check(game.mode=="win","Completion failed")
		verify_screen("win")
	for level_id in [4,8]:
		game.start_level(level_id)
		await settle()
		verify_screen("room_%d" % level_id)
		for witness in game.board.level.solution:
			game.select_piece(int(witness.id))
			game.rotated = witness.rot
			game.place_at(Vector2i(int(witness.x),int(witness.y)))
		await settle()
		verify_screen("room_%d_complete" % level_id)
		game.start_level(level_id)
		await settle()
		game.show_hint()
		check(game.selected>=0,"Room hint failed")
	for locale in ["ar","pt_BR","ru","tr"]:
		game.locale = locale
		game.show_home()
		await settle()
		verify_screen("home_"+locale)
	print("Rendered UI checks: %d failures" % failures)
	quit(1 if failures else 0)
