extends Node3D
const Board = preload("res://scripts/board.gd")
const AssetLibrary = preload("res://scripts/asset_library.gd")
var assets := AssetLibrary.new()
var materials: Dictionary = {}
const SAVE = "user://progress.json"
const PALETTE = [Color("eb9b79"),Color("80b9ad"),Color("f0cd78"),Color("9c9bc8"),Color("83a8d1"),Color("e7b2bd")]
const LANG = {
"en":["Organize 3D","Choose a room","Drawer","Fridge","Closet","Level","Select an item, then drag it onto the board.","Rotate","Return","Reset","Home","Beautifully organized!","Next","Placed","Challenge code","Language","Sound","Hint","Placement blocked","Select or drag an item","Daily challenge","Copy code","Copied","Replay","Tap a placed item to move it","Back"],
"ar":["ترتيب ثلاثي الأبعاد","اختر المساحة","الأدراج","الثلاجة","الخزانة","المرحلة","اختر قطعة ثم اسحبها إلى اللوحة.","تدوير","إرجاع","إعادة","الرئيسية","ترتيب رائع!","التالي","القطع","رمز التحدي","اللغة","الصوت","تلميح","المكان غير مناسب","اختر قطعة أو اسحبها","تحدي اليوم","نسخ الرمز","تم النسخ","إعادة اللعب","المس قطعة موضوعة لتحريكها","رجوع"],
"pt_BR":["Organize 3D","Escolha um ambiente","Gaveta","Geladeira","Armário","Fase","Escolha uma peça e arraste para o tabuleiro.","Girar","Retirar","Reiniciar","Início","Tudo organizado!","Próximo","Peças","Código do desafio","Idioma","Som","Dica","Posição bloqueada","Escolha uma peça","Desafio diário","Copiar código","Copiado","Jogar novamente","Toque numa peça para movê-la","Voltar"],
"ru":["Порядок 3D","Выберите комнату","Ящик","Холодильник","Шкаф","Уровень","Выберите предмет и перетащите на поле.","Поворот","Убрать","Сброс","Главная","Отличный порядок!","Далее","Предметы","Код задания","Язык","Звук","Подсказка","Место занято","Выберите предмет","Задание дня","Копировать код","Скопировано","Повтор","Нажмите на предмет, чтобы переместить","Назад"],
"tr":["Düzenleme 3D","Alan seç","Çekmece","Buzdolabı","Dolap","Seviye","Bir parça seç ve alana sürükle.","Döndür","Kaldır","Sıfırla","Ana menü","Harika düzen!","Sonraki","Parçalar","Görev kodu","Dil","Ses","İpucu","Yer uygun değil","Bir parça seç","Günlük görev","Kodu kopyala","Kopyalandı","Tekrar oyna","Taşımak için parçaya dokun","Geri"]}
var levels: Array = []
var level_index := 0
var board: Board
var selected := -1
var rotated := false
var dragging := false
var world: Node3D
var cam: Camera3D
var ui: Control
var status: Label
var inventory: VBoxContainer
var progress: Label
var hint_node: Node3D
var preview: Node3D
var pieces: Dictionary = {}
var mode := "home"
var locale := "en"
var sound_enabled := true
var completed: Array = []
var audio: AudioStreamPlayer
var actions: Array = []
var moves := 0
var drag_anchor := Vector2i.ZERO
var dragging_from_inventory := false
var inventory_start := Vector2.ZERO
var inventory_moved := false
var last_preview_cell := Vector2i(-999,-999)
var last_preview_id := -1
var last_preview_rot := false
var inventory_buttons: Dictionary = {}
var play_header: PanelContainer
var play_tray: PanelContainer
const MotionTweens = preload("res://addons/tidy_motion/tweens_selected.gd")
const MotionConfetti = preload("res://addons/tidy_motion/confetti_selected.gd")
const MotionShader = preload("res://addons/tidy_motion/transition.gdshader")
var motion_tweens := MotionTweens.new()
var motion_confetti := MotionConfetti.new()
var motion_overlay: ColorRect
var motion_material: ShaderMaterial
var motion_transition: Tween
var preview_target := Vector3.ZERO
var preview_valid := false
var preview_model: Node3D
var preview_marker: MeshInstance3D
var piece_rotations: Dictionary = {}
var settle_tweens: Dictionary = {}

func _ready() -> void:
	var file := FileAccess.open("res://data/levels.json", FileAccess.READ)
	if file == null:
		push_error("Missing puzzle data")
		return
	levels = JSON.parse_string(file.get_as_text())
	load_progress()
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("dbe8e4")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff3db")
	environment.ambient_light_energy = 0.57
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-30,0)
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30,135,0)
	fill.light_color = Color("d7eafc")
	fill.light_energy = 0.24
	add_child(fill)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 8.3
	cam.position = Vector3(2.4,10,9)
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.make_current()
	world = Node3D.new()
	add_child(world)
	# Native viewport canvas, with explicit logical coordinates.
	ui = Control.new()
	ui.name = "GameUI"
	add_child(ui)
	ui.z_index = 100
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.clip_contents = false
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	layout_ui()
	get_viewport().size_changed.connect(layout_ui)
	var theme_ui := Theme.new()
	theme_ui.default_font_size = 27
	ui.theme = theme_ui
	Engine.max_fps = 60
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	motion_overlay = ColorRect.new()
	layer.add_child(motion_overlay)
	motion_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	motion_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	motion_material = ShaderMaterial.new()
	motion_material.shader = MotionShader
	motion_overlay.material = motion_material
	motion_overlay.hide()
	audio = AudioStreamPlayer.new()
	audio.stream = create_click()
	audio.volume_db = -12
	add_child(audio)
	show_home()

func layout_ui() -> void:
	if not is_instance_valid(ui):
		return
	var design := Vector2(720,1280)
	ui.size = design
	ui.position = (get_viewport().get_visible_rect().size - design) * 0.5
	if mode == "play":
		finish_play_layout.call_deferred()

# The board is framed in the actual space between the two HUD panels.
# Logical cells, solver rules and ray-to-cell mapping are unchanged.
func play_area() -> Rect2:
	# Stable logical coordinates. Container resize signals must not feed back
	# into the camera calculation while Godot is still laying out children.
	var top := ui.position.y+148.0
	var bottom := ui.position.y+886.0
	if is_instance_valid(play_header):
		top = play_header.get_global_rect().end.y+12.0
	if is_instance_valid(play_tray):
		bottom = play_tray.get_global_rect().position.y-12.0
	return Rect2(Vector2(ui.position.x+12.0,top),Vector2(696.0,maxf(100.0,bottom-top)))

func projected_board_bounds(padding: float = 0.0, height: float = 0.08) -> Rect2:
	var half_w := float(board.level.w)*0.5+padding
	var half_h := float(board.level.h)*0.5+padding
	var bounds := Rect2(cam.unproject_position(Vector3(-half_w,0.08,-half_h)),Vector2.ZERO)
	for x in [-half_w,half_w]:
		for z in [-half_h,half_h]:
			for y in [-0.22,height]:
				bounds = bounds.expand(cam.unproject_position(Vector3(x,y,z)))
	return bounds

func fit_play_area() -> void:
	if mode != "play" or board == null or not is_instance_valid(play_header) or not is_instance_valid(play_tray):
		return
	var view := get_viewport().get_visible_rect()
	play_header.position = Vector2(18.0,16.0)
	play_tray.position = Vector2(18.0,900.0)
	var target := play_area()
	# No horizontal yaw: use nearly all screen width while preserving 3D depth.
	cam.position = Vector3(0,12,5.5)
	cam.look_at(Vector3.ZERO)
	cam.size = 8.3
	var bounds := projected_board_bounds(0.34,0.95)
	var factor := minf(target.size.x/maxf(bounds.size.x,1.0),target.size.y/maxf(bounds.size.y,1.0))
	cam.size /= maxf(factor,0.01)
	bounds = projected_board_bounds(0.34,0.95)
	var delta := target.get_center()-bounds.get_center()
	var units_per_pixel := cam.size/maxf(view.size.x,1.0)
	cam.position += cam.global_transform.basis.x*(-delta.x*units_per_pixel)
	cam.position += cam.global_transform.basis.y*(delta.y*units_per_pixel)

func reveal_screen(circle: bool = false) -> void:
	if not is_instance_valid(motion_overlay):
		return
	if motion_transition != null and motion_transition.is_valid():
		motion_transition.kill()
	motion_material.set_shader_parameter("animation",8 if circle else 0)
	motion_material.set_shader_parameter("progress",1.0)
	motion_overlay.show()
	motion_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion_transition.tween_method(func(v: float): motion_material.set_shader_parameter("progress",v),1.0,0.0,0.24)
	motion_transition.tween_callback(motion_overlay.hide)

func animate_button(b: Button) -> void:
	b.pivot_offset = b.size*0.5
	var old: Tween = b.get_meta("motion_tween") if b.has_meta("motion_tween") else null
	if old != null and old.is_valid():
		old.kill()
	b.scale = Vector2.ONE
	var tw := b.create_tween()
	b.set_meta("motion_tween",tw)
	motion_tweens.add_pulse(tw,b,{"amount":1.035,"duration":0.18})

func _process(delta: float) -> void:
	if mode == "play" and is_instance_valid(preview):
		var weight := 1.0-exp(-24.0*delta)
		preview.position = preview.position.lerp(preview_target,weight)

func create_click() -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(2204)
	for i in range(1102):
		var seconds := float(i)/22050.0
		var value := int(10000.0 * exp(-seconds*95.0) * sin(TAU*550.0*seconds))
		bytes.encode_s16(i*2,value)
	sample.data = bytes
	return sample

func t(i: int) -> String:
	return LANG[locale][i]

func load_progress() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var f := FileAccess.open(SAVE,FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		var lang = data.get("locale","en")
		if LANG.has(lang): locale = lang
		completed = data.get("completed",[])
		sound_enabled = data.get("sound",true)

func save_progress() -> void:
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"locale":locale,"completed":completed,"sound":sound_enabled}))

func clear_ui() -> void:
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	ui.layout_direction = Control.LAYOUT_DIRECTION_RTL if locale == "ar" else Control.LAYOUT_DIRECTION_LTR

func clear_world() -> void:
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()
	for tw in settle_tweens.values():
		if tw is Tween and tw.is_valid(): tw.kill()
	settle_tweens.clear()
	piece_rotations.clear()
	pieces.clear()
	preview_model = null
	preview_marker = null
	hint_node = null
	preview = null
	last_preview_id = -1

func style(bg: Color, radius: int = 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func panel(rect: Rect2) -> VBoxContainer:
	var p := PanelContainer.new()
	ui.add_child(p)
	p.position = rect.position
	p.custom_minimum_size = Vector2(rect.size.x,maxf(rect.size.y,80.0))
	p.size = p.custom_minimum_size
	var surface := style(Color("fcf9f1"),24)
	surface.shadow_color = Color(0.12,0.25,0.22,0.22)
	surface.shadow_size = 7
	surface.shadow_offset = Vector2(0,4)
	surface.set_border_width_all(2)
	surface.border_color = Color("dcb77a")
	p.add_theme_stylebox_override("panel",surface)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	p.add_child(v)
	return v

func label(parent: Control, value: String, font_size: int=26) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Color("244b47"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func button(parent: Control, value: String, callback: Callable, height: int=58) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",23)
	b.add_theme_color_override("font_color",Color.WHITE)
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	b.add_theme_color_override("font_pressed_color",Color.WHITE)
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var normal := style(Color("305c43"),22)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0,3)
	normal.shadow_color = Color(0.10,0.25,0.20,0.25)
	normal.set_border_width_all(2)
	normal.border_color = Color("e9c47c")
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",style(Color("397e75"),22))
	b.add_theme_stylebox_override("pressed",style(Color("194b47"),22))
	b.add_theme_stylebox_override("disabled",style(Color("b5c3bd"),15))
	b.pressed.connect(func(): animate_button(b))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation",8)
	parent.add_child(r)
	return r

func menu_background() -> void:
	var bg := ColorRect.new()
	bg.name = "MenuBackground"
	bg.color = Color("f0f5ee")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	bg.position = Vector2(-2000,-2000)
	bg.size = Vector2(4720,5280)

func icon_texture(kind: String) -> Texture2D:
	var path := "res://assets/ui/"+kind+".svg"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func show_home() -> void:
	mode = "home"
	dragging = false
	dragging_from_inventory = false
	clear_world()
	world.hide()
	clear_ui()
	menu_background()
	var heading := panel(Rect2(22,22,676,80))
	label(heading,"TIDYVANTA",54)
	label(heading,t(0),26)
	var hero := TextureRect.new()
	hero.texture = icon_texture("home_hero")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.position = Vector2(30,168)
	hero.size = Vector2(660,297)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hero)
	var p := panel(Rect2(22,472,676,80))
	label(p,t(1),28)
	for i in range(3):
		var idx := i*4
		var kind: String = ["drawer","fridge","closet"][i]
		var room := button(p,t(i+2),func(): show_levels(idx),100)
		room.icon = icon_texture(kind)
		room.expand_icon = true
		room.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		room.add_theme_constant_override("icon_max_width",78)
		room.add_theme_font_size_override("font_size",29)
		room.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := ProgressBar.new()
	bar.max_value = levels.size()
	bar.value = completed.size()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	bar.add_theme_stylebox_override("background",style(Color("dce7dc"),8))
	bar.add_theme_stylebox_override("fill",style(Color("78a987"),8))
	p.add_child(bar)
	label(p,"%02d / %02d" % [completed.size(),levels.size()],21)
	button(p,t(20),daily,64)
	var r := row(p)
	button(r,t(15),show_language,62)
	button(r,t(16)+(" ✓" if sound_enabled else " ×"),toggle_sound,62)
	reveal_screen()

func daily() -> void:
	var day := Time.get_date_dict_from_system()
	start_level((int(day.year)*372+int(day.month)*31+int(day.day))%levels.size())

func toggle_sound() -> void:
	sound_enabled = not sound_enabled
	save_progress()
	show_home()

func show_language() -> void:
	clear_world()
	world.hide()
	clear_ui()
	menu_background()
	var p := panel(Rect2(45,165,630,0))
	label(p,t(15),38)
	for lang in LANG:
		var code: String = lang
		button(p,{"en":"English","ar":"العربية","pt_BR":"Português","ru":"Русский","tr":"Türkçe"}[lang],func(): choose_language(code),75)
	button(p,t(25),show_home)

func choose_language(code: String) -> void:
	locale = code
	save_progress()
	show_home()

func show_levels(start: int) -> void:
	mode = "home"
	clear_world()
	world.hide()
	clear_ui()
	menu_background()
	var p := panel(Rect2(30,100,660,0))
	label(p,t(2+int(start/4)),38)
	for i in range(start,start+4):
		var idx := i
		button(p,t(5)+" %02d" % (i+1)+("  ✓" if completed.has(i+1) else ""),func(): start_level(idx),88)
	button(p,t(10),show_home)
	reveal_screen()

func start_level(idx: int) -> void:
	cam.size = 8.3
	dragging_from_inventory = false
	level_index = idx
	mode = "play"
	selected = -1
	rotated = false
	dragging = false
	moves = 0
	actions.clear()
	clear_world()
	world.show()
	clear_ui()
	board = Board.new(levels[idx])
	build_world()
	var p := panel(Rect2(18,16,684,80))
	play_header = p.get_parent() as PanelContainer
	var r := row(p)
	button(r,t(10),show_home,52)
	button(r,t(9),func(): start_level(level_index),52)
	var info := row(p)
	var stage := label(info,t(5)+" %02d / 12" % (idx+1),24)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.autowrap_mode = TextServer.AUTOWRAP_OFF
	stage.clip_text = true
	stage.custom_minimum_size.y = 32
	progress = label(info,"",21)
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress.autowrap_mode = TextServer.AUTOWRAP_OFF
	progress.clip_text = true
	progress.custom_minimum_size.y = 32
	var bottom := panel(Rect2(18,900,684,80))
	play_tray = bottom.get_parent() as PanelContainer
	status = label(bottom,t(6),20)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.clip_text = true
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.custom_minimum_size.y = 32
	inventory = VBoxContainer.new()
	inventory.add_theme_constant_override("separation",6)
	bottom.add_child(inventory)
	var commands := row(bottom)
	button(commands,t(7),rotate_selected,58)
	button(commands,t(8),return_selected,58)
	button(commands,t(17),show_hint,58)
	refresh_inventory()
	# Wait for actual container layout; the previous fixed target overlapped the HUD.
	fit_play_area.call_deferred()
	finish_play_layout.call_deferred()
	reveal_screen(true)

func finish_play_layout() -> void:
	await get_tree().process_frame
	if mode == "play":
		fit_play_area()

func board_origin() -> Vector3:
	return Vector3(-float(board.level.w)*0.5,0,-float(board.level.h)*0.5)

func build_world() -> void:
	var w := float(board.level.w)
	var h := float(board.level.h)
	var theme_name: String = board.level.theme
	var frame_color: Color = {"drawer":Color("b78f6b"),"fridge":Color("82aeb6"),"closet":Color("c89f7a")}[theme_name]
	# Keep decoration inside the compact frame so the playable grid dominates.
	box(world,Vector3(0,-0.36,0),Vector3(w+0.62,0.42,h+0.62),frame_color.darkened(0.12))
	box(world,Vector3(0,-0.16,0),Vector3(w+0.45,0.28,h+0.45),frame_color)
	for y in range(int(h)):
		for x in range(int(w)):
			var zone: String = board.level.zones[y][x]
			var color: Color = Color("e9dfc6") if zone=="." else (Color("d2e7dc") if zone=="A" else Color("efd9cc"))
			box(world,board_origin()+Vector3(x+0.5,-0.01,y+0.5),Vector3(0.96,0.08,0.96),color)
	for z in [-h/2-0.12,h/2+0.12]:
		box(world,Vector3(0,0.17,z),Vector3(w+0.5,0.44,0.2),frame_color)
	for x in [-w/2-0.12,w/2+0.12]:
		box(world,Vector3(x,0.17,0),Vector3(0.2,0.44,h),frame_color)
	if theme_name=="fridge":
		box(world,Vector3(0,0.29,-h/2-0.12),Vector3(w+0.5,0.55,0.18),frame_color.lightened(0.25))
	elif theme_name=="closet":
		box(world,Vector3(0,0.29,-h/2-0.12),Vector3(w+0.5,0.55,0.18),frame_color.lightened(0.15))
		box(world,Vector3(0,0.58,-h/2-0.12),Vector3(w+0.38,0.09,0.09),Color("a18a69"))
	else:
		box(world,Vector3(0,-0.12,h/2+0.25),Vector3(1.2,0.16,0.12),Color("e4c6a4"))

func mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if materials.has(key):
		return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.82
	materials[key] = m
	return m

func mesh(parent: Node3D, shape: Mesh, pos: Vector3, c: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = mat(c)
	parent.add_child(instance)
	instance.position = pos
	return instance

func box(parent: Node3D, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent,shape,pos,c)

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, c: Color, top: float=-1) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius if top < 0 else top
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 20
	return mesh(parent,shape,pos,c)

func sphere(parent: Node3D,pos: Vector3,scale_value: Vector3,c: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 8
	var node := mesh(parent,shape,pos,c)
	node.scale = scale_value
	return node

func model(parent: Node3D,item: Dictionary,sz: Vector2i, pos: Vector3,turn: bool = false) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	var c: Color = PALETTE[int(item.color)%PALETTE.size()]
	box(n,Vector3(0,0.035,0),Vector3(sz.x-0.13,0.07,sz.y-0.13),c.darkened(0.23))
	var body := Node3D.new()
	n.add_child(body)
	var base_size := Vector2(float(sz.y),float(sz.x)) if turn else Vector2(sz)
	if turn:
		body.rotation.y = PI/2.0
	var fitted := assets.attach(str(item.kind),body,base_size*0.82,0.85)
	if fitted != null:
		body.position.y = 0.075
		return n
	body.scale = Vector3(base_size.x*0.86,1,base_size.y*0.86)
	match item.kind:
		"spoon","fork","knife","whisk":
			var steel := Color("bfcbd0")
			box(body,Vector3(0,0.14,0.12),Vector3(0.14,0.13,0.52),c)
			if item.kind=="fork":
				for j in range(4): box(body,Vector3(-0.15+j*0.1,0.14,-0.24),Vector3(0.055,0.06,0.35),steel)
			elif item.kind=="knife": box(body,Vector3(0,0.14,-0.23),Vector3(0.23,0.07,0.42),steel)
			else: sphere(body,Vector3(0,0.14,-0.22),Vector3(0.37,0.12,0.46),steel)
		"cup","bowl":
			cylinder(body,Vector3(0,0.23,0),0.33,0.35,c,0.41)
			cylinder(body,Vector3(0,0.42,0),0.34,0.035,c.darkened(0.35))
		"juice","milk","jar":
			if item.kind=="jar":
				cylinder(body,Vector3(0,0.28,0),0.33,0.48,c)
				cylinder(body,Vector3(0,0.55,0),0.34,0.09,Color("f4e5c4"))
			else:
				box(body,Vector3(0,0.34,0),Vector3(0.64,0.59,0.65),c)
				box(body,Vector3(0,0.34,0.335),Vector3(0.48,0.23,0.025),Color("fff1d9"))
				cylinder(body,Vector3(0,0.68,0),0.11,0.1,Color("fff1d9"))
		"fruit":
			for j in range(3): sphere(body,Vector3(-0.23+j*0.23,0.22,0),Vector3(0.38,0.38,0.38),c.lightened(j*0.08))
		"shirt","towel":
			box(body,Vector3(0,0.19,0),Vector3(0.79,0.23,0.66),c)
			box(body,Vector3(0,0.32,0),Vector3(0.72,0.06,0.6),c.lightened(0.16))
			box(body,Vector3(0,0.36,0),Vector3(0.11,0.02,0.6),c.darkened(0.12))
		"shoe":
			box(body,Vector3(0,0.11,0),Vector3(0.45,0.11,0.82),Color("eee5d4"))
			sphere(body,Vector3(0,0.23,0.08),Vector3(0.47,0.36,0.75),c)
		"hat":
			cylinder(body,Vector3(0,0.11,0),0.44,0.06,c.darkened(0.1))
			cylinder(body,Vector3(0,0.26,0),0.31,0.28,c,0.24)
		"bag":
			box(body,Vector3(0,0.29,0),Vector3(0.7,0.5,0.7),c)
			box(body,Vector3(0,0.56,0),Vector3(0.35,0.08,0.1),c.darkened(0.3))
		_:
			box(body,Vector3(0,0.24,0),Vector3(0.76,0.4,0.75),c)
			box(body,Vector3(0,0.47,0),Vector3(0.8,0.07,0.79),c.lightened(0.22))
	return n

func refresh_inventory() -> void:
	if not is_instance_valid(inventory): return
	for child in inventory.get_children():
		inventory.remove_child(child)
		child.queue_free()
	inventory_buttons.clear()
	var strip: HBoxContainer
	for i in range(board.level.items.size()):
		if i % 4 == 0:
			strip = row(inventory)
		var id := i
		var item: Dictionary = board.level.items[i]
		var b := button(strip,"",func(): pass,76)
		b.name = "Piece_%d" % id
		b.icon = icon_texture(str(item.kind))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width",45)
		b.add_theme_font_size_override("font_size",17)
		b.button_down.connect(func(): begin_inventory_drag(id))
		inventory_buttons[i] = b
	update_inventory()

func update_inventory() -> void:
	for id in inventory_buttons:
		var b: Button = inventory_buttons[id]
		var item: Dictionary = board.level.items[id]
		var turn: bool = rotated if selected==id else (board.placed[id].rot if board.placed.has(id) else false)
		var sz: Vector2i = board.size_of(id,turn)
		b.text = "%d×%d" % [sz.x,sz.y] + (" ✓" if board.placed.has(id) else "")
		var normal := style(PALETTE[int(item.color)].darkened(0.52 if selected==id else 0.35),12)
		normal.content_margin_left = 4
		normal.content_margin_right = 4
		normal.content_margin_top = 4
		normal.content_margin_bottom = 4
		if selected==id:
			normal.set_border_width_all(3)
			normal.border_color = Color("fff2bb")
		b.add_theme_stylebox_override("normal",normal)
		b.add_theme_stylebox_override("hover",normal)
	progress.text = t(13)+"  %d / %d   ·   %d" % [board.placed.size(),board.level.items.size(),moves]

func begin_inventory_drag(id: int) -> void:
	if mode != "play": return
	select_piece(id)
	dragging_from_inventory = true
	inventory_start = get_viewport().get_mouse_position()
	inventory_moved = false
	drag_anchor = Vector2i.ZERO

func _input(event: InputEvent) -> void:
	if mode != "play" or not (dragging_from_inventory or dragging):
		return
	if event is InputEventMouseMotion:
		if dragging_from_inventory and event.position.distance_to(inventory_start) > 18.0:
			inventory_moved = true
		if dragging or inventory_moved:
			show_preview(cell_at(event.position)-drag_anchor)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var should_place := dragging or inventory_moved
		var target := cell_at(event.position)-drag_anchor
		dragging = false
		dragging_from_inventory = false
		inventory_moved = false
		remove_preview()
		# Defer until GUI has received the release, so no button sticks.
		if should_place:
			place_at.call_deferred(target)

func select_piece(id: int) -> void:
	if selected != id:
		selected = id
		rotated = board.placed[id].rot if board.placed.has(id) else false
	var sz: Vector2i = board.size_of(id,rotated)
	status.text = "%s  #%d  ·  %d × %d" % [t(19),id+1,sz.x,sz.y]
	update_inventory()

func rotate_selected() -> void:
	if selected < 0: return
	rotated = not rotated
	var sz: Vector2i = board.size_of(selected,rotated)
	status.text = "%s  #%d  ·  %d × %d" % [t(7),selected+1,sz.x,sz.y]
	update_inventory()
	if board.placed.has(selected):
		var p: Vector2i = board.placed[selected].pos
		if board.put(selected,p,rotated):
			moves += 1
			actions.append({"id":selected,"x":p.x,"y":p.y,"rot":rotated})
			render_pieces()
			refresh_inventory()
		else:
			rotated = not rotated
			update_inventory()
			status.text = t(18)

func return_selected() -> void:
	if selected < 0: return
	if board.placed.erase(selected):
		moves += 1
		actions.append({"id":selected,"remove":true})
		render_pieces()
		refresh_inventory()

func render_pieces() -> void:
	# Preserve nodes that have not changed. Only the moved item gets an animation.
	for id in pieces.keys():
		if not board.placed.has(id):
			var old: Node3D = pieces[id]
			if settle_tweens.has(id):
				settle_tweens[id].kill()
				settle_tweens.erase(id)
			pieces.erase(id)
			piece_rotations.erase(id)
			old.queue_free()
	for id in board.placed:
		var p: Dictionary = board.placed[id]
		var sz: Vector2i = board.size_of(id,p.rot)
		var pos := board_origin()+Vector3(p.pos.x+sz.x*0.5,0.08,p.pos.y+sz.y*0.5)
		var existing: Node3D = pieces.get(id)
		var previous_turn: bool = piece_rotations.get(id,p.rot)
		if is_instance_valid(existing) and previous_turn == p.rot and existing.position.distance_to(pos)<0.002:
			continue
		if settle_tweens.has(id):
			settle_tweens[id].kill()
			settle_tweens.erase(id)
		var start := pos+Vector3(0,0.28,0)
		if is_instance_valid(existing):
			start = existing.position
			if previous_turn != p.rot:
				existing.queue_free()
				existing = null
		if not is_instance_valid(existing):
			existing = model(world,board.level.items[id],sz,start,p.rot)
			if previous_turn != p.rot:
				existing.rotation.y = -PI/2.0 if p.rot else PI/2.0
			pieces[id] = existing
		piece_rotations[id] = p.rot
		var tw := existing.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(existing,"position",pos,0.19)
		tw.parallel().tween_property(existing,"rotation:y",0.0,0.19)
		settle_tweens[id] = tw

func cell_at(screen: Vector2) -> Vector2i:
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	if abs(direction.y) < 0.001: return Vector2i(-100,-100)
	var point := origin + direction*((0.08-origin.y)/direction.y)-board_origin()
	return Vector2i(floori(point.x),floori(point.z))

func _unhandled_input(event: InputEvent) -> void:
	if mode != "play": return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var cell := cell_at(event.position)
		drag_anchor = Vector2i.ZERO
		if selected < 0:
			for id in board.placed:
				var p: Dictionary = board.placed[id]
				if Rect2i(p.pos,board.size_of(id,p.rot)).has_point(cell):
					select_piece(id)
					drag_anchor = cell - Vector2i(p.pos)
					break
		dragging = selected >= 0
		if dragging: show_preview(cell-drag_anchor)

func remove_preview() -> void:
	last_preview_id = -1
	if is_instance_valid(preview):
		world.remove_child(preview)
		preview.queue_free()
	preview = null
	preview_model = null
	preview_marker = null

func show_preview(cell: Vector2i) -> void:
	if selected < 0 or cell.x < -1 or cell.y < -1 or cell.x > int(board.level.w) or cell.y > int(board.level.h):
		remove_preview()
		return
	var sz: Vector2i = board.size_of(selected,rotated)
	var valid := board.accepts(selected,cell,rotated)
	var color := Color("64d6a3") if valid else Color("ed8f80")
	var center := board_origin()+Vector3(cell.x+sz.x*0.5,0.095,cell.y+sz.y*0.5)
	if last_preview_id!=selected or last_preview_rot!=rotated or not is_instance_valid(preview):
		remove_preview()
		preview = Node3D.new()
		world.add_child(preview)
		preview.position = center
		preview_marker = box(preview,Vector3.ZERO,Vector3(sz.x-0.08,0.05,sz.y-0.08),color)
		preview_model = model(preview,board.level.items[selected],sz,Vector3(0,0.17,0),rotated)
	last_preview_id = selected
	last_preview_cell = cell
	last_preview_rot = rotated
	preview_target = center
	preview_valid = valid
	preview_marker.material_override = mat(color)

func place_at(cell: Vector2i) -> void:
	if mode != "play" or selected < 0: return
	if not board.put(selected,cell,rotated):
		status.text = t(18)
		return
	moves += 1
	actions.append({"id":selected,"x":cell.x,"y":cell.y,"rot":rotated})
	if sound_enabled: audio.play()
	selected = -1
	rotated = false
	if is_instance_valid(hint_node):
		world.remove_child(hint_node)
		hint_node.queue_free()
		hint_node = null
	render_pieces()
	refresh_inventory()
	status.text = t(6)
	if board.complete(): win()

func show_hint() -> void:
	var solver := Board.new(board.level)
	solver.placed = board.placed.duplicate(true)
	if not solver.solve():
		status.text = t(9)+" / "+t(17)
		return
	for id in solver.placed:
		if not board.placed.has(id):
			select_piece(id)
			var p: Dictionary = solver.placed[id]
			rotated = p.rot
			update_inventory()
			var sz: Vector2i = board.size_of(id,p.rot)
			if is_instance_valid(hint_node):
				world.remove_child(hint_node)
				hint_node.queue_free()
			hint_node = box(world,board_origin()+Vector3(p.pos.x+sz.x*0.5,0.08,p.pos.y+sz.y*0.5),Vector3(sz.x-0.1,0.09,sz.y-0.1),Color("f6d568"))
			status.text = t(17)+"  #%d" % (id+1)
			return

func win() -> void:
	mode = "win"
	if not completed.has(level_index+1): completed.append(level_index+1)
	save_progress()
	var f := FileAccess.open("user://last_replay.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"level":level_index+1,"actions":actions}))
	clear_ui()
	var p := panel(Rect2(25,36,670,0))
	label(p,t(11),39)
	label(p,"%s · %02d · %d" % [t(5),level_index+1,moves],27)
	var stars := row(p)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(3):
		var star := TextureRect.new()
		star.texture = icon_texture("star_gold")
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(88,88)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars.add_child(star)
		star.pivot_offset = Vector2(44,44)
		var tw := star.create_tween()
		tw.tween_interval(float(i)*0.065)
		motion_tweens.add_appear(tw,star,{"duration":0.36})
	var celebration := Node2D.new()
	ui.add_child(celebration)
	celebration.position = Vector2(360,290)
	motion_confetti.burst(celebration)
	var bottom := panel(Rect2(25,925,670,0))
	label(bottom,t(14)+"  TV1-%02d" % (level_index+1),26)
	button(bottom,t(21),func(): DisplayServer.clipboard_set("Tidyvanta TV1-%02d" % (level_index+1)))
	var r := row(bottom)
	button(r,t(23),func(): start_level(level_index))
	button(r,t(12) if level_index<11 else t(10),next_level)
	button(bottom,t(10),show_home)

func next_level() -> void:
	if level_index < levels.size()-1: start_level(level_index+1)
	else: show_home()
