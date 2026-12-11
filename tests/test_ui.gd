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
	await create_timer(0.62).timeout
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

func pointer_button(point: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = point
	e.global_position = point
	e.pressed = pressed
	root.push_input(e,true)

func pointer_move(point: Vector2, held: bool = false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = point
	e.global_position = point
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(e,true)

func verify_inventory_drag() -> void:
	var witness: Dictionary = game.board.level.solution[1]
	var id := int(witness.id)
	game.select_piece(id)
	game.rotated = witness.rot
	var b: Button = game.inventory_buttons[id]
	var source := b.get_global_rect().get_center()
	var sz: Vector2i = game.board.size_of(id,witness.rot)
	var cell := Vector2i(int(witness.x),int(witness.y))
	var point3: Vector3 = game.board_origin()+Vector3(cell.x+sz.x*0.5,0.08,cell.y+sz.y*0.5)
	var target: Vector2 = game.cam.unproject_position(point3)+Vector2(0,game.DRAG_LIFT_PX)
	pointer_move(source)
	await process_frame
	pointer_button(source,true)
	check(game.dragging_from_inventory,"Inventory drag not captured")
	pointer_move(target,true)
	await process_frame
	check(game.drag_cell(target)==cell,"Inventory drag centre alignment incorrect")
	check(game.preview_valid and is_instance_valid(game.preview_marker),"Valid drop preview missing")
	check(game.marker_edges.size()==4,"Drop outline missing")
	pointer_button(target,false)
	await settle()
	check(game.board.placed.has(id),"Dragging from inventory did not place item")
	if not game.board.placed.has(id): return
	check(game.board.placed[id].pos==cell,"Drag landed at wrong cell")
	var prior: Dictionary = game.board.placed[id].duplicate()
	var moves: int = game.moves
	var grab3: Vector3 = game.board_origin()+Vector3(cell.x+0.5,0.08,cell.y+0.5)
	var grab: Vector2 = game.cam.unproject_position(grab3)
	pointer_move(grab)
	await process_frame
	pointer_button(grab,true)
	check(game.selected==id and game.dragging,"Placed item did not capture pointer")
	check(game.drag_cell(grab)==cell,"Placed item jumped on pickup")
	pointer_move(source,true)
	await process_frame
	pointer_button(source,false)
	await settle()
	check(game.board.placed[id]==prior and game.moves==moves,"Drop outside board changed placed item")
	check(not is_instance_valid(game.preview) and game.pieces[id].visible,"Cancel left invisible item")
	# A conflicting position must stay red and must not mutate the puzzle.
	pointer_move(grab)
	await process_frame
	pointer_button(grab,true)
	var other: Dictionary = game.board.level.solution[0]
	var conflict3: Vector3 = game.board_origin()+Vector3(float(other.x)+0.5,0.08,float(other.y)+0.5)
	var conflict: Vector2 = game.cam.unproject_position(conflict3)
	pointer_move(conflict,true)
	await process_frame
	check(not game.preview_valid,"Occupied drop incorrectly marked valid")
	pointer_button(conflict,false)
	await settle()
	check(game.board.placed[id]==prior and game.moves==moves,"Invalid drop mutated puzzle")
	print("Drag checks: inventory centre, real pointer release, regrab and invalid-drop rollback")

# Rendered desktop pointer stress test; not a physical Android measurement.
func verify_drag_stress() -> void:
	var witness: Dictionary = game.board.level.solution[1]
	var id := int(witness.id)
	game.select_piece(id)
	game.rotated = witness.rot
	var b: Button = game.inventory_buttons[id]
	var source := b.get_global_rect().get_center()
	var sz: Vector2i = game.board.size_of(id,witness.rot)
	var target3: Vector3 = game.board_origin()+Vector3(float(witness.x)+sz.x*0.5,0.08,float(witness.y)+sz.y*0.5)
	var target: Vector2 = game.cam.unproject_position(target3)+Vector2(0,game.DRAG_LIFT_PX)
	var original: Dictionary = game.board.placed.duplicate(true)
	var moves_before: int = game.moves
	var elapsed: Array[float] = []
	var stable_children: int = game.world.get_child_count()
	var before_memory := Performance.get_monitor(Performance.MEMORY_STATIC)
	for attempt in range(12):
		pointer_move(source)
		await process_frame
		pointer_button(source,true)
		for fraction in [0.5,0.75,1.0]:
			var start := Time.get_ticks_usec()
			pointer_move(source.lerp(target,fraction),true)
			await process_frame
			await RenderingServer.frame_post_draw
			elapsed.append(float(Time.get_ticks_usec()-start)/1000.0)
		pointer_move(source,true)
		pointer_button(source,false)
		await process_frame
		await process_frame
		check(not game.dragging_from_inventory and not game.dragging,"Stress drag left capture active")
		check(not is_instance_valid(game.preview),"Stress drag left a preview")
		check(game.board.placed==original and game.moves==moves_before,"Stress cancellation changed board")
		check(game.world.get_child_count()==stable_children,"Stress drag left scene nodes")
	await settle()
	elapsed.sort()
	var p95: float = elapsed[mini(elapsed.size()-1,int(ceil(elapsed.size()*0.95))-1)]
	var after_memory := Performance.get_monitor(Performance.MEMORY_STATIC)
	var report := {"environment":"Linux software-rendered desktop, not Android","gestures":12,"rendered_samples":elapsed.size(),"median_frame_ms":elapsed[int(elapsed.size()/2)],"p95_frame_ms":p95,"static_memory_before_bytes":before_memory,"static_memory_after_bytes":after_memory,"world_children_before":stable_children,"world_children_after":game.world.get_child_count()}
	var f := FileAccess.open("res://build/drag-performance.json",FileAccess.WRITE)
	check(f!=null,"Performance evidence cannot be saved")
	if f!=null:
		f.store_string(JSON.stringify(report,"  "))
		f.close()
	print("Desktop drag stress: ",JSON.stringify(report))

func verify_screen(name: String) -> void:
	var buttons: Array[Button] = []
	collect_buttons(game.get_node("GameUI"),buttons)
	check(not buttons.is_empty(),name+" has no buttons")
	var bounds := root.get_visible_rect()
	for b in buttons:
		check(b.is_visible_in_tree() and b.size.x > 20 and b.size.y > 20,name+" invalid button "+b.text)
		var stylebox := b.get_theme_stylebox("normal")
		check(stylebox is StyleBoxTexture and (stylebox as StyleBoxTexture).texture != null,name+" missing reference skin "+b.text)
		var r := b.get_global_rect()
		check(bounds.grow(2).encloses(r),name+" button outside viewport: "+b.text)
		if b.has_meta("play_control"):
			var glyph: TextureRect = b.get_node("PlayGlyph")
			check(glyph.texture!=null and glyph.texture.resource_path.contains("play_icon_"),"Play control glyph missing")
			check(r.encloses(glyph.get_global_rect()),"Play glyph clipped")
			if b.has_node("PlayCaption"):
				var caption: Label = b.get_node("PlayCaption")
				var font: Font = caption.get_theme_font("font")
				var size_value: int = caption.get_theme_font_size("font_size")
				check(size_value>=20 and font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_value).x<=caption.size.x,"Play caption clipped: "+caption.text)
				check(r.encloses(caption.get_global_rect()),"Play caption outside control")
		if b.has_meta("home_utility"):
			var glyph: TextureRect = b.get_node("ButtonVisual/UtilityGlyph")
			var caption: Label = b.get_node("ButtonVisual/UtilityCaption")
			var font: Font = caption.get_theme_font("font")
			var font_size: int = caption.get_theme_font_size("font_size")
			check(glyph.texture!=null and glyph.texture.resource_path.contains("home_icon_"),name+" utility glyph missing")
			check(font_size>=24,name+" utility caption too small")
			check(font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=caption.size.x,name+" utility caption horizontally clipped: "+caption.text)
			check(font.get_height(font_size)<=caption.size.y,name+" utility caption vertically clipped: "+caption.text)
			check(caption.position.y+caption.size.y<=b.size.y-18,name+" utility caption too close to frame")
			check(glyph.position.y+glyph.size.y<caption.position.y,name+" utility icon overlaps caption")
		if b.has_node("ButtonVisual"):
			var visual: Control = b.get_node("ButtonVisual")
			check(r.grow(2).encloses(visual.get_global_rect()),name+" button artwork outside hit area: "+b.text)
			for child in visual.get_children():
				if child is Control:
					check(r.grow(2).encloses(child.get_global_rect()),name+" visual child outside button: "+b.text)
					check(bounds.grow(2).encloses(child.get_global_rect()),name+" visual child outside viewport: "+b.text)
	var img := root.get_texture().get_image()
	check(img != null and not img.is_empty(),name+" screenshot unavailable")
	if img == null or img.is_empty(): return
	var count := 0
	var total := 0
	for y in range(0,img.get_height(),4):
		for x in range(0,img.get_width(),4):
			var c := img.get_pixel(x,y)
			total += 1
			if c.r > 0.55 and c.g > 0.32 and c.r-c.b > 0.16 and c.g-c.b > 0.07:
				count += 1
	check(count > total*0.005,name+" no visible warm gold reference-art pixels")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/screenshots"))
	check(img.save_png("res://build/screenshots/"+name+".png")==OK,"Screenshot write failed")

func verify_large_board() -> void:
	var area: Rect2 = game.play_area()
	var frame: Rect2 = game.projected_board_bounds(0.36,1.15,-0.60)
	check(area.grow(2.0).encloses(frame),"Board frame clips HUD at level "+str(game.level_index+1))
	if game.mode=="play":
		var metrics: Vector3 = game.play_ui_metrics()
		for item_button in game.inventory_buttons.values():
			var card: Button = item_button
			check(absf(card.size.y-metrics.z)<0.1,"Adaptive item height mismatch")
			check(game.play_tray.get_global_rect().encloses(card.get_global_rect()),"Item card clips tray")
			var thumb: TextureRect = card.get_node("RealItemPreview")
			check(card.get_global_rect().encloses(thumb.get_global_rect()),"Adaptive icon clips card")
		if game.extra_height()>=300.0:
			check(metrics.z>=108.0,"Tall viewport did not enlarge inventory")
	var top: Rect2 = game.play_header.get_global_rect()
	var bottom: Rect2 = game.play_tray.get_global_rect()
	check(not top.intersects(frame) and not bottom.intersects(frame),"Board overlaps actual HUD")
	print("HUD bounds: ",top," / ",bottom,"; play area: ",area,"; board frame: ",frame)
	var inner: Rect2 = game.projected_board_bounds(0.0,0.08)
	var rendered := root.get_texture().get_image()
	var sx := float(rendered.get_width())/root.get_visible_rect().size.x
	var sy := float(rendered.get_height())/root.get_visible_rect().size.y
	var bright := 0
	var sampled := 0
	for y in range(int(inner.position.y*sy),int(inner.end.y*sy),4):
		for x in range(int(inner.position.x*sx),int(inner.end.x*sx),4):
			if x<0 or y<0 or x>=rendered.get_width() or y>=rendered.get_height(): continue
			var color := rendered.get_pixel(x,y)
			sampled += 1
			if minf(color.r,minf(color.g,color.b))>0.93: bright += 1
	print("Level %02d: near-white board pixels %.2f%%" % [game.level_index+1,100.0*float(bright)/maxi(1,sampled)])
	check(sampled>0 and float(bright)/maxi(1,sampled)<0.18,"Board overexposed")
	var baseline_width: float = root.get_visible_rect().size.x*float(game.board.level.w)/8.3
	check(inner.size.x>=baseline_width*1.25,"Board width has not increased enough")
	check(inner.size.x>=area.size.x*0.75,"Board not using available width")
	for y in range(int(game.board.level.h)):
		for x in range(int(game.board.level.w)):
			var position: Vector3 = game.board_origin()+Vector3(x+0.5,0.08,y+0.5)
			var screen: Vector2 = game.cam.unproject_position(position)
			check(area.has_point(screen),"Cell hidden behind HUD")
			check(game.cell_at(screen)==Vector2i(x,y),"Ray mapping incorrect after camera fit")
	print("Level %02d: board width %.1f logical px, baseline %.1f, gain %.1f%%" % [game.level_index+1,inner.size.x,baseline_width,(inner.size.x/baseline_width-1.0)*100.0])

func verify_room_levels(start: int) -> void:
	var buttons: Array[Button] = []
	collect_buttons(game.ui,buttons)
	var cards: Array[int] = []
	for b in buttons:
		if b.has_meta("level_card"):
			var idx := int(b.get_meta("level_card"))
			cards.append(idx)
			check(b.disabled==not game.is_level_unlocked(idx),"Level button lock mismatch")
			var caption: Label = b.get_node("ButtonVisual/LevelItemCount")
			check(caption.text.begins_with(str(game.LEVEL_WORDS[game.locale][0])),"Wrong item-count label")
			if b.disabled:
				check(b.has_node("ButtonVisual/LevelLockIcon"),"Locked level icon missing")
			else:
				var launch: TextureRect = b.get_node("ButtonVisual/LevelPlayIcon")
				check(launch.size.x>=70 and launch.size.y>=70,"Start icon too small")
			check(b.size.x>=320 and b.size.y>=320,"Level card too small")
			var visual: Control = b.get_node("ButtonVisual")
			for child in visual.get_children():
				if child is TextureRect:
					check(child.texture!=null,"Level item art missing")
	check(cards==[start,start+1,start+2,start+3],"Wrong room level cards: "+str(cards))
	var count_label: Label = game.ui.find_child("RoomProgressNumber",true,false)
	check(count_label!=null and count_label.text_direction==Control.TEXT_DIRECTION_LTR,"Progress numbers not LTR")

func verify_assist_settings() -> void:
	var initial_lift: bool = game.drag_assist
	var initial_guide: bool = game.placement_guide
	await click_button(find_button("Drag lift"))
	await click_button(find_button("Drop guide"))
	check(game.drag_assist!=initial_lift and game.placement_guide!=initial_guide,"Assist settings buttons failed")
	game.load_progress()
	check(game.drag_assist!=initial_lift and game.placement_guide!=initial_guide,"Assist settings not persisted")
	await click_button(find_button("Home"))
	game.start_level(0)
	await settle()
	var assist_solution: Dictionary = game.board.level.solution[0]
	game.select_piece(int(assist_solution.id))
	game.rotated = assist_solution.rot
	var valid_cell := Vector2i(int(assist_solution.x),int(assist_solution.y))
	game.show_preview(valid_cell)
	check(game.preview_valid and is_instance_valid(game.preview) and not game.preview_marker.visible,"Guide off must preserve valid 3D preview")
	game.dragging_from_inventory = true
	check(game.drag_pointer(Vector2(200,200))==Vector2(200,200),"Drag lift off did not preserve pointer position")
	game.cancel_drag()
	game.show_settings()
	await settle()
	await click_button(find_button("Drag lift"))
	await click_button(find_button("Drop guide"))
	check(game.drag_assist==initial_lift and game.placement_guide==initial_guide,"Assist settings restore failed")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.locale = "en"
	game.completed.clear()
	game.save_progress()
	check(game.is_level_unlocked(0),"First level must be open")
	for idx in range(1,12):
		check(not game.is_level_unlocked(idx),"Fresh save unlocked level "+str(idx+1))
	game.show_home()
	await settle()
	verify_screen("home")
	var backdrop: TextureRect = game.ui.get_node("HomeSceneBackground")
	check(backdrop.texture != null and backdrop.texture.resource_path.ends_with("home_scene.svg"),"Home scene texture missing")
	check(backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE,"Home background intercepts input")
	check(backdrop.get_global_rect().grow(1).encloses(root.get_visible_rect()),"Home background does not cover viewport")
	check(backdrop.get_index()==0,"Home background must be behind all controls")
	var hero: TextureRect = game.ui.get_node("Hero")
	check(hero.texture is AtlasTexture and (hero.texture as AtlasTexture).atlas.resource_path.ends_with("hero.webp"),"Actual reference hero not installed")
	check(game.world.get_child_count()==0 and not game.world.visible,"Home must be fully 2D")
	var home_cards: Array[Button] = [find_button("Drawer"),find_button("Fridge"),find_button("Closet")]
	for i in range(home_cards.size()):
		var b := home_cards[i]
		check(b.size.x>=650 and b.size.y>=185,"Home room button too small")
		if i>0:
			check(home_cards[i-1].get_global_rect().end.y < b.get_global_rect().position.y,"Home rooms overlap")
	var drawer := home_cards[0]
	var fixed_rect := drawer.get_global_rect()
	var press_event := InputEventMouseButton.new()
	press_event.position = fixed_rect.get_center()
	press_event.global_position = press_event.position
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.pressed = true
	# Move the synthetic pointer before pressing; then sample actual rendered
	# frames rather than racing the timer against the software renderer.
	var hover_event := InputEventMouseMotion.new()
	hover_event.position = press_event.position
	hover_event.global_position = press_event.position
	root.push_input(hover_event,true)
	await process_frame
	root.push_input(press_event,true)
	var visual: Control = drawer.get_node("ButtonVisual")
	check(drawer.button_pressed,"Native button did not receive press")
	check(drawer.has_meta("home_tween"),"Press animation was not started")
	var deadline := Time.get_ticks_msec()+500
	while visual.scale.x>=0.98 and Time.get_ticks_msec()<deadline:
		await process_frame
		await RenderingServer.frame_post_draw
	check(visual.scale.x<0.98,"Home button did not visibly compress")
	check(drawer.button_pressed,"Native button released before pointer up")
	check(drawer.get_global_rect()==fixed_rect,"Home hit target moved")
	print("Home press: scale=",visual.scale," native_pressed=",drawer.button_pressed)
	var release_event := press_event.duplicate() as InputEventMouseButton
	release_event.pressed = false
	root.push_input(release_event,true)
	await settle()
	check(find_button("Level 01")!=null,"Native home action did not navigate")
	game.show_home()
	await settle()
	for room_title in ["Fridge","Closet"]:
		await click_button(find_button(room_title))
		var expected := 4 if room_title=="Fridge" else 8
		verify_room_levels(expected)
		verify_screen("levels_"+room_title.to_lower())
		await click_button(find_button("Drawer"))
		verify_room_levels(0)
		await click_button(find_button("Home"))
		await settle()
	await click_button(find_button("Settings"))
	check(find_button("Home")!=null,"Settings action failed")
	verify_screen("settings")
	var before_volume: int = game.volume_percent
	await click_button(find_button("Volume"))
	check(game.volume_percent!=before_volume,"Volume setting did not work")
	var before_shadows: bool = game.shadows_enabled
	await click_button(find_button("Shadows"))
	check(game.shadows_enabled!=before_shadows and game.game_sun.shadow_enabled==game.shadows_enabled,"Shadow toggle failed")
	game.load_progress()
	check(game.shadows_enabled!=before_shadows,"Settings were not saved")
	await click_button(find_button("Shadows"))
	for i in range(3): await click_button(find_button("Volume"))
	check(game.volume_percent==before_volume,"Volume did not restore")
	await verify_assist_settings()
	await click_button(find_button("Home"))
	await click_button(find_button("Language"))
	check(find_button("English")!=null,"Language action failed")
	await click_button(find_button("English"))
	var old_sound: bool = game.sound_enabled
	await click_button(find_button("Sound"+(" ✓" if old_sound else " ×")))
	check(game.sound_enabled!=old_sound,"Sound toggle failed")
	await click_button(find_button("Sound"+(" ✓" if game.sound_enabled else " ×")))
	check(game.sound_enabled==old_sound,"Sound restore failed")
	await click_button(find_button("Daily challenge"))
	check(game.mode=="play" and game.level_index==0,"Daily challenge bypassed fresh-save locks")
	game.show_home()
	await settle()
	await click_button(find_button("Drawer"))
	verify_screen("levels")
	verify_room_levels(0)
	check(find_button("Level 01")!=null,"Room navigation failed")
	await click_button(find_button("Level 02"))
	check(game.mode=="home","Locked button started a puzzle")
	game.start_level(4)
	check(game.mode=="home","Direct entry bypassed campaign lock")
	verify_screen("levels_locked")
	await click_button(find_button("Level 01"))
	check(game.mode=="play","Start level button did not navigate")
	if game.mode=="play":
		game.win()
		check(game.mode=="play" and not game.is_level_unlocked(1),"Incomplete board unlocked next level")
		verify_screen("play")
		for item_button in game.inventory_buttons.values():
			var thumb: TextureRect = item_button.get_node("RealItemPreview")
			check(thumb.texture != null and thumb.texture.resource_path.begins_with("res://assets/premium/items/"),"Item thumbnail must be actual rendered 3D model")
		verify_large_board()
		check(game.world.visible and game.world.get_child_count()>0,"Gameplay must remain real 3D")
		game.show_hint()
		check(game.selected>=0,"Hint failed")
		var sample: Dictionary = game.board.level.solution[0]
		game.select_piece(int(sample.id))
		game.rotated = sample.rot
		game.show_preview(Vector2i(int(sample.x),int(sample.y)))
		var original_preview: Node3D = game.preview
		game.show_preview(Vector2i(int(sample.x)+1,int(sample.y)))
		check(game.preview==original_preview,"Preview recreated between adjacent cells")
		await settle()
		check(game.preview.position.distance_to(game.preview_target)<0.03,"Preview interpolation failed to settle")
		game.remove_preview()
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
		await verify_inventory_drag()
		await verify_drag_stress()
		verify_screen("play_drag_checked")
		for witness in game.board.level.solution:
			game.select_piece(int(witness.id))
			game.rotated = witness.rot
			game.place_at(Vector2i(int(witness.x),int(witness.y)))
		await settle()
		check(game.mode=="win","Completion failed")
		verify_screen("win")
	check(game.is_level_unlocked(1) and not game.is_level_unlocked(2),"First win must unlock only stage two")
	game.completed.clear()
	game.load_progress()
	check(game.completed.has(1) and game.is_level_unlocked(1) and not game.is_level_unlocked(2),"Progress did not survive save reload")
	game.show_levels(0)
	await settle()
	verify_room_levels(0)
	verify_screen("levels_after_first_win")
	for level_id in range(12):
		check(game.is_level_unlocked(level_id),"Sequential stage not unlocked")
		game.start_level(level_id)
		await settle()
		verify_large_board()
		if level_id in [3,7,11]:
			verify_screen("large_level_%02d" % (level_id+1))
		if level_id in [4,8]:
			verify_screen("room_%d" % level_id)
		var remaining_hints: int = game.hints_left
		game.show_hint()
		check(game.selected>=0 and game.hints_left==remaining_hints-1,"Room hint failed")
		for witness in game.board.level.solution:
			game.select_piece(int(witness.id))
			game.rotated = witness.rot
			game.place_at(Vector2i(int(witness.x),int(witness.y)))
		await settle()
		check(game.mode=="win" and game.completed.has(level_id+1),"Stage completion not saved")
		if level_id<11:
			check(game.is_level_unlocked(level_id+1),"Next level failed to unlock")
		if level_id<10:
			check(not game.is_level_unlocked(level_id+2),"Campaign unlocked a level too early")
		if level_id in [4,8]:
			verify_screen("room_%d_complete" % level_id)
	check(game.completed.size()==12,"Full campaign progression failed")
	check(game.best_stars.size()==12,"Star ratings not recorded")
	game.expert_mode = true
	game.start_level(0)
	await settle()
	game.show_hint()
	check(game.hints_left==0 and game.selected==-1,"Expert mode allowed a hint")
	game.expert_mode = false
	game.save_progress()
	game.completed.clear()
	game.load_progress()
	check(game.completed.size()==12,"Campaign completion not persisted")
	print("Campaign locks: all 12 stages completed sequentially; replay and persistence verified")
	for locale in ["ar","pt_BR","ru","tr"]:
		game.locale = locale
		game.show_home()
		await settle()
		verify_screen("home_"+locale)
		game.show_settings()
		await settle()
		verify_screen("settings_"+locale)
		var options := 0
		var setting_controls: Array[Button] = []
		collect_buttons(game.ui,setting_controls)
		for control in setting_controls:
			if control.has_meta("settings_option"): options += 1
		check(options==10,"Localized settings must have ten functional controls")
		game.show_home()
		await settle()
		await click_button(find_button(game.t(3)))
		verify_room_levels(4)
		verify_screen("levels_"+locale)
		game.start_level(3)
		await settle()
		verify_large_board()
		verify_screen("play_"+locale)
	print("Rendered UI checks: %d failures" % failures)
	quit(1 if failures else 0)
