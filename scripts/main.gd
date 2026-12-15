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
var inventory: Control
var progress: Label
var hint_node: Node3D
var preview: Node3D
var pieces: Dictionary = {}
var mode := "home"
var ads_bridge: Object
var ad_next_pending := false
var home_action_pending := false
var locale := "en"
var sound_enabled := true
var volume_percent := 75
var vibration_enabled := true
var shadows_enabled := true
var reduced_motion := false
var timer_enabled := true
var expert_mode := false
var drag_assist := true
var placement_guide := true
var best_stars: Dictionary = {}
var game_sun: DirectionalLight3D
var hints_left := 3
var hints_used := 0
var elapsed_seconds := 0.0
var play_timer: Label
const SETTINGS_WORDS = {"en":["Volume","Vibration","Shadows","Reduced motion","Timer","Expert mode","On","Off","Hints left","No hints left","Best stars","Time"],"ar":["مستوى الصوت","الاهتزاز","الظلال","تقليل الحركة","المؤقت","وضع الخبير","تشغيل","إيقاف","التلميحات","نفدت التلميحات","أفضل النجوم","الوقت"],"pt_BR":["Volume","Vibração","Sombras","Menos movimento","Cronômetro","Modo especialista","Sim","Não","Dicas restantes","Sem dicas","Melhores estrelas","Tempo"],"ru":["Громкость","Вибрация","Тени","Меньше движения","Таймер","Эксперт","Вкл.","Выкл.","Подсказки","Нет подсказок","Лучшие звёзды","Время"],"tr":["Ses düzeyi","Titreşim","Gölgeler","Az hareket","Zamanlayıcı","Uzman modu","Açık","Kapalı","İpuçları","İpucu kalmadı","En iyi yıldızlar","Süre"]}

var completed: Array = []
var audio: AudioStreamPlayer
var actions: Array = []
var moves := 0
var drag_anchor := Vector2i.ZERO
var grab_offset := Vector2.ZERO
var drop_pending := false
var play_generation := 0
const DRAG_LIFT_PX := 34.0
const DRAG_THRESHOLD_PX := 12.0
var marker_edges: Array[MeshInstance3D] = []
var dragging_from_inventory := false
var inventory_start := Vector2.ZERO
var inventory_moved := false
var last_preview_cell := Vector2i(-999,-999)
var last_preview_id := -1
var last_preview_rot := false
var inventory_buttons: Dictionary = {}
var play_header: Panel
var item_card_height := 74.0
var play_tray: Panel
var stage_bar: ProgressBar
var premium_textures: Dictionary = {}
var surface_materials: Dictionary = {}
var surface_manifest: Dictionary = {}
var release_position := Vector3.ZERO
var release_id := -1
var hidden_piece := -1
const CREAM := Color("fff0d2")
const INK := Color("203f2e")
const GOLD := Color("e3b75a")
const PREMIUM := "res://assets/premium/"
const EXTRA = {
	"en":["Progress","Settings","All rooms","Textures: Poly Haven • Kenney","Sound on","Sound off"],
	"ar":["التقدّم","الإعدادات","جميع الغرف","الخامات: Poly Haven • Kenney","الصوت مفعّل","الصوت متوقف"],
	"pt_BR":["Progresso","Configurações","Todos os ambientes","Texturas: Poly Haven • Kenney","Som ligado","Som desligado"],
	"ru":["Прогресс","Настройки","Все комнаты","Текстуры: Poly Haven • Kenney","Звук включён","Звук выключен"],
	"tr":["İlerleme","Ayarlar","Tüm odalar","Dokular: Poly Haven • Kenney","Ses açık","Ses kapalı"]
}
const LEVEL_WORDS = {
	"en":["Items","Play","Locked"],
	"ar":["القطع","ابدأ","مقفلة"],
	"pt_BR":["Peças","Jogar","Bloqueada"],
	"ru":["Предметы","Играть","Закрыт"],
	"tr":["Parçalar","Oyna","Kilitli"]
}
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
	if FileAccess.file_exists("res://data/premium_materials.json"):
		var source := FileAccess.open("res://data/premium_materials.json",FileAccess.READ)
		var parsed: Variant = JSON.parse_string(source.get_as_text())
		if parsed is Dictionary:
			surface_manifest = parsed.get("stages",{})
	load_progress()
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("294b38")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff3db")
	environment.ambient_light_energy = 0.38
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-30,0)
	sun.light_energy = 0.55
	sun.light_color = Color("fff2dd")
	sun.shadow_enabled = shadows_enabled
	game_sun = sun
	sun.directional_shadow_max_distance = 20.0
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 0.8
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
	audio.volume_db = linear_to_db(float(volume_percent)/100.0)-9.0
	add_child(audio)
	show_home()
	if Engine.has_singleton("TidyvantaAds"):
		ads_bridge = Engine.get_singleton("TidyvantaAds")
		ads_bridge.connect("next_ready", _ad_next_ready)
		ads_bridge.call("start", locale)

func layout_ui() -> void:
	if not is_instance_valid(ui):
		return
	var design := Vector2(720,1280)
	ui.size = design
	ui.position = (get_viewport().get_visible_rect().size - design) * 0.5
	if mode == "play" or mode == "win":
		if is_instance_valid(play_tray):
			var bottom := 1272.0 if mode=="play" else 1264.0
			play_tray.position.y = bottom+extra_height()*0.5-play_tray.size.y-ad_banner_reserve()
		finish_play_layout.call_deferred()

# The board is framed in the actual space between the two HUD panels.
# Logical cells, solver rules and ray-to-cell mapping are unchanged.
func play_area() -> Rect2:
	# Stable logical coordinates. Container resize signals must not feed back
	# into the camera calculation while Godot is still laying out children.
	var top := ui.position.y+148.0
	var bottom := ui.position.y+886.0
	if is_instance_valid(play_header):
		top = play_header.get_global_rect().end.y+6.0
	if is_instance_valid(play_tray):
		bottom = play_tray.get_global_rect().position.y-6.0
	return Rect2(Vector2(ui.position.x+5.0,top),Vector2(710.0,maxf(100.0,bottom-top)))

func projected_board_bounds(padding: float = 0.0, height: float = 0.08, low: float = -0.22) -> Rect2:
	var half_w := float(board.level.w)*0.5+padding
	var half_h := float(board.level.h)*0.5+padding
	var bounds := Rect2(cam.unproject_position(Vector3(-half_w,low,-half_h)),Vector2.ZERO)
	for x in [-half_w,half_w]:
		for z in [-half_h,half_h]:
			for y in [low,height]:
				bounds = bounds.expand(cam.unproject_position(Vector3(x,y,z)))
	return bounds

func fit_play_area() -> void:
	if mode not in ["play","win"] or board == null or not is_instance_valid(play_header) or not is_instance_valid(play_tray):
		return
	var view := get_viewport().get_visible_rect()
	var target := play_area().grow(-4.0)
	# Turn the rectangular board lengthwise to use portrait screen space.
	# Ray projection still maps to the original logical grid.
	cam.position = Vector3(4.8,16,0)
	cam.look_at(Vector3.ZERO)
	cam.size = 8.3
	var bounds := projected_board_bounds(0.36,1.15,-0.60)
	var factor := minf(target.size.x/maxf(bounds.size.x,1.0),target.size.y/maxf(bounds.size.y,1.0))
	cam.size /= maxf(factor,0.01)
	bounds = projected_board_bounds(0.36,1.15,-0.60)
	var delta := target.get_center()-bounds.get_center()
	var units_per_pixel := cam.size/maxf(view.size.x,1.0)
	cam.position += cam.global_transform.basis.x*(-delta.x*units_per_pixel)
	cam.position += cam.global_transform.basis.y*(delta.y*units_per_pixel)

func reveal_screen(circle: bool = false) -> void:
	if not is_instance_valid(motion_overlay):
		return
	if reduced_motion:
		if motion_transition != null and motion_transition.is_valid(): motion_transition.kill()
		motion_overlay.hide()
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
	if mode=="play":
		elapsed_seconds += delta
		if is_instance_valid(play_timer) and timer_enabled:
			var seconds := int(elapsed_seconds)
			play_timer.text = "%02d:%02d" % [int(seconds/60),seconds%60]
	if mode == "play" and is_instance_valid(preview):
		var weight := 1.0-exp(-32.0*delta)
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
		completed.clear()
		var saved: Variant = data.get("completed",[])
		if saved is Array:
			for entry in saved:
				if entry is int or entry is float:
					var number := int(entry)
					if float(number)==float(entry) and number>=1 and number<=levels.size() and not completed.has(number):
						completed.append(number)
		sound_enabled = bool(data.get("sound",true))
		volume_percent = clampi(int(data.get("volume",75)),25,100)
		vibration_enabled = bool(data.get("vibration",true))
		shadows_enabled = bool(data.get("shadows",true))
		reduced_motion = bool(data.get("reduced_motion",false))
		timer_enabled = bool(data.get("timer",true))
		expert_mode = bool(data.get("expert",false))
		drag_assist = bool(data.get("drag_assist",true))
		placement_guide = bool(data.get("placement_guide",true))
		var stars: Variant = data.get("best_stars",{})
		if stars is Dictionary: best_stars = stars

func save_progress() -> void:
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"locale":locale,"completed":completed,"sound":sound_enabled,"volume":volume_percent,"vibration":vibration_enabled,"shadows":shadows_enabled,"reduced_motion":reduced_motion,"timer":timer_enabled,"expert":expert_mode,"drag_assist":drag_assist,"placement_guide":placement_guide,"best_stars":best_stars}))

func clear_ui() -> void:
	ad_next_pending = false
	if is_instance_valid(ads_bridge): ads_bridge.call("showBanner", false)
	inventory_buttons.clear()
	play_header = null
	play_tray = null
	stage_bar = null
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	ui.layout_direction = Control.LAYOUT_DIRECTION_LTR

func clear_world() -> void:
	play_generation += 1
	drop_pending = false
	dragging = false
	dragging_from_inventory = false
	inventory_moved = false
	marker_edges.clear()
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()
	for tw in settle_tweens.values():
		if tw is Tween and tw.is_valid(): tw.kill()
	settle_tweens.clear()
	piece_rotations.clear()
	pieces.clear()
	surface_materials.clear()
	materials.clear()
	release_id = -1
	hidden_piece = -1
	preview_model = null
	preview_marker = null
	hint_node = null
	preview = null
	last_preview_id = -1

# -------- Premium 2.5D UI: original reference raster artwork + live controls --------
func extra(i: int) -> String:
	return EXTRA[locale][i]

func premium_texture(kind: String) -> Texture2D:
	if premium_textures.has(kind):
		return premium_textures[kind]
	var path := PREMIUM+kind+".webp"
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			premium_textures[kind] = tex
		return tex
	return null

func icon_texture(kind: String) -> Texture2D:
	var path := "res://assets/premium/items/"+kind+".png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	path = "res://assets/ui/"+kind+".svg"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func skin(kind: String, tint: Color = Color.WHITE, margin: float = 0.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = premium_texture(kind)
	s.modulate_color = tint
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		s.set_texture_margin(side,margin)
		s.set_content_margin(side,0.0)
	return s

func style(bg: Color, radius: int = 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	return s

func picture(parent: Control, kind: String, rect: Rect2, stretch: bool = false) -> TextureRect:
	var image := TextureRect.new()
	image.name = "Art_"+kind
	image.texture = premium_texture(kind)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE if stretch else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	image.position = rect.position
	image.size = rect.size
	return image

func plate(parent: Control, rect: Rect2, kind: String = "cream_tile") -> Panel:
	var p := Panel.new()
	p.name = "PremiumPanel"
	p.add_theme_stylebox_override("panel",skin(kind,Color.WHITE,18.0))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(p)
	p.position = rect.position
	p.size = rect.size
	return p

func text_at(parent: Control, value: String, rect: Rect2, font_size: int = 25, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0.12,0.18,0.12,0.2) if color==CREAM else Color.TRANSPARENT)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.position = rect.position
	l.size = rect.size
	return l

func set_button_skin(b: Button, kind: String, margin: float = 0.0) -> void:
	b.add_theme_stylebox_override("normal",skin(kind,Color.WHITE,margin))
	b.add_theme_stylebox_override("hover",skin(kind,Color(1.08,1.06,1.03),margin))
	b.add_theme_stylebox_override("pressed",skin(kind,Color(0.82,0.86,0.78),margin))
	b.add_theme_stylebox_override("disabled",skin(kind,Color(0.68,0.69,0.66),margin))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func button_motion(b: Button, down: bool) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	if b.has_meta("premium_motion"):
		var old: Tween = b.get_meta("premium_motion")
		if old != null and old.is_valid():
			old.kill()
	b.pivot_offset = b.size*0.5
	var tw := b.create_tween()
	b.set_meta("premium_motion",tw)
	if down:
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b,"scale",Vector2.ONE*0.94,0.075)
	else:
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b,"scale",Vector2.ONE,0.19)

# A native Button owns each hit area; art and labels do not swallow input.
# Its text remains available for accessibility and the automation tests.
func premium_button(parent: Control, rect: Rect2, title: String, callback: Callable, kind: String = "green_button", visible_text: String = "", font_size: int = 25, show_text: bool = true, animate: bool = true) -> Button:
	var b := Button.new()
	b.text = title
	b.tooltip_text = title
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for c in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(c,Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size",18)
	var margin := 18.0 if kind in ["cream_tile","gold_tile"] else 0.0
	set_button_skin(b,kind,margin)
	parent.add_child(b)
	b.position = rect.position
	b.size = rect.size
	b.pivot_offset = rect.size*0.5
	if show_text:
		var color := CREAM if kind=="green_button" else INK
		var caption := text_at(b,title if visible_text.is_empty() else visible_text,Rect2(10,0,rect.size.x-20,rect.size.y),font_size,color)
		caption.name = "Caption"
	if animate:
		b.button_down.connect(func(): button_motion(b,true))
		b.button_up.connect(func(): button_motion(b,false))
	b.pressed.connect(callback)
	return b

func toolbar_button(parent: Control, rect: Rect2, title: String, callback: Callable, art: String, caption: bool = true) -> Button:
	var b := premium_button(parent,rect,title,callback,"cream_tile","",22,false)
	var h := rect.size.y-30.0 if caption else rect.size.y-8.0
	picture(b,art,Rect2(6,3,rect.size.x-12,h))
	if caption:
		text_at(b,title,Rect2(4,rect.size.y-31,rect.size.x-8,27),20,INK)
	return b

func entrance(c: Control, delay: float = 0.0) -> void:
	c.pivot_offset = c.size*0.5
	c.scale = Vector2.ONE*0.91
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c,"modulate:a",1.0,0.18).set_delay(delay)
	tw.tween_property(c,"scale",Vector2.ONE,0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)

func make_progress(parent: Control, rect: Rect2, maximum: int, value: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(1,maximum)
	bar.value = value
	bar.show_percentage = false
	var back := style(Color("cfb589"),12)
	back.set_border_width_all(2)
	back.border_color = Color("fff1c9")
	var fill := style(Color("78ab37"),12)
	fill.set_border_width_all(2)
	fill.border_color = Color("bce46c")
	bar.add_theme_stylebox_override("background",back)
	bar.add_theme_stylebox_override("fill",fill)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	bar.position = rect.position
	bar.size = rect.size
	return bar

func extra_height() -> float:
	return maxf(0.0,get_viewport().get_visible_rect().size.y-1280.0)

func menu_background(with_hero: bool = true) -> void:
	var bg := ColorRect.new()
	bg.name = "MenuBackground"
	bg.color = Color("284734")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	bg.position = Vector2(-2000,-2000)
	bg.size = Vector2(4720,5280)
	var h := extra_height()
	picture(ui,"green_surface",Rect2(0,-h*0.5,720,1280+h),true)
	if with_hero:
		var hero := picture(ui,"hero",Rect2(0,-h*0.5,720,510+h*0.28),true)
		hero.name = "Hero"
	picture(ui,"wood_surface",Rect2(0,1108+h*0.35,720,172+h*0.15),true)

# Home-only controls. A fixed native Button owns the hit region.
func home_press(b: Button, visual: Control, down: bool) -> void:
	if b.has_meta("home_tween"):
		var previous: Tween = b.get_meta("home_tween")
		if previous != null and previous.is_valid():
			previous.kill()
	var tw := b.create_tween()
	b.set_meta("home_tween",tw)
	if down:
		tw.tween_property(visual,"scale",Vector2.ONE*0.95,0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(visual,"modulate",Color(0.90,0.90,0.90),0.065)
	else:
		tw.tween_property(visual,"scale",Vector2.ONE,0.055)
		tw.parallel().tween_property(visual,"modulate",Color.WHITE,0.055)
		tw.chain().tween_callback(func(): home_release_pulse(b,visual))

func home_release_pulse(b: Button, visual: Control) -> void:
	if not is_instance_valid(b) or not is_instance_valid(visual):
		return
	var tw := b.create_tween()
	b.set_meta("home_tween",tw)
	motion_tweens.add_pulse(tw,visual,{"amount":1.025,"duration":0.10})

func home_action(b: Button, action: Callable) -> void:
	if home_action_pending:
		return
	home_action_pending = true
	if sound_enabled:
		audio.play()
	var tw := b.create_tween()
	tw.tween_interval(0.165)
	tw.tween_callback(func():
		if is_instance_valid(b) and b.is_inside_tree():
			action.call()
	)

func home_button(rect: Rect2, title: String, action: Callable, kind: String) -> Button:
	var b := Button.new()
	b.text = title
	b.tooltip_text = title
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	# Explicit geometry uses left-origin coordinates in every locale.
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(key,Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size",18)
	var texture := load("res://assets/ui/home_"+kind+".svg") as Texture2D
	var transparent := StyleBoxTexture.new()
	transparent.texture = texture
	transparent.modulate_color = Color.TRANSPARENT
	for key in ["normal","hover","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(key,transparent)
	ui.add_child(b)
	b.position = rect.position
	b.size = rect.size
	var visual := Control.new()
	visual.name = "ButtonVisual"
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.add_child(visual)
	visual.size = rect.size
	visual.pivot_offset = rect.size*0.5
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(art)
	art.size = rect.size
	b.button_down.connect(func(): home_press(b,visual,true))
	b.button_up.connect(func(): home_press(b,visual,false))
	b.pressed.connect(func(): home_action(b,action))
	return b

func home_room(rect: Rect2, kind: String, title: String, action: Callable) -> Button:
	var b := home_button(rect,title,action,kind)
	var visual: Control = b.get_node("ButtonVisual")
	var height := rect.size.y
	var image_size := minf(204.0,height-14.0)
	picture(visual,kind,Rect2(16,(height-image_size)*0.5,image_size,image_size))
	var label_x := image_size+25.0
	text_at(visual,title,Rect2(label_x,8,rect.size.x-label_x-110,height-16),38,Color("403324"))
	picture(visual,"play_button",Rect2(rect.size.x-103,(height-77)*0.5,77,77))
	return b

func home_utility(rect: Rect2, title: String, action: Callable, art: String) -> void:
	var b := home_button(rect,title,action,"utility")
	b.set_meta("home_utility",true)
	var visual: Control = b.get_node("ButtonVisual")
	# Standalone transparent glyph, not a miniature second button.
	var glyph := TextureRect.new()
	glyph.name = "UtilityGlyph"
	var icon_key := "sound_off" if art=="sound" and not sound_enabled else art
	glyph.texture = load("res://assets/ui/home_icon_"+icon_key+".svg") as Texture2D
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(glyph)
	glyph.position = Vector2((rect.size.x-76.0)*0.5,12)
	glyph.size = Vector2(76,76)
	# The sound glyph communicates state; keep the visible caption short in all locales.
	var caption := text_at(visual,t(16) if art=="sound" else title,Rect2(15,92,rect.size.x-30,42),28,CREAM)
	caption.name = "UtilityCaption"
	var bold_font := FontVariation.new()
	bold_font.base_font = caption.get_theme_font("font")
	bold_font.variation_embolden = 0.65
	caption.add_theme_font_override("font",bold_font)
	var font_size := 28
	while font_size>24 and bold_font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>caption.size.x-4:
		font_size -= 1
	caption.add_theme_font_size_override("font_size",font_size)
	caption.add_theme_color_override("font_shadow_color",Color(0.03,0.12,0.06,0.8))
	caption.add_theme_constant_override("shadow_offset_x",0)
	caption.add_theme_constant_override("shadow_offset_y",2)

# Home-only illustration. It is never a hit target or a gameplay surface.
func home_scene_background() -> void:
	var h := extra_height()
	var backdrop := TextureRect.new()
	backdrop.name = "HomeSceneBackground"
	backdrop.texture = preload("res://assets/ui/home_scene.svg")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(backdrop)
	backdrop.position = Vector2(0,-h*0.5)
	backdrop.size = Vector2(720,1280+h)

func show_home() -> void:
	mode = "home"
	home_action_pending = false
	dragging = false
	dragging_from_inventory = false
	clear_world()
	world.hide()
	clear_ui()
	home_scene_background()
	var h := extra_height()
	var top := -h*0.5
	var hero_height := 265.0+h*0.18
	var hero := picture(ui,"hero",Rect2(0,top,720,hero_height),true)
	hero.name = "Hero"
	var original := premium_texture("hero")
	if original != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = original
		atlas.region = Rect2(0,0,original.get_width(),original.get_height()*0.53)
		hero.texture = atlas
	var summary := plate(ui,Rect2(58,top+hero_height+5,604,76),"green_button")
	picture(summary,"medal",Rect2(11,2,59,70))
	text_at(summary,extra(0),Rect2(80,3,255,34),25,CREAM)
	text_at(summary,"%02d / %02d" % [completed.size(),levels.size()],Rect2(380,3,190,34),26,CREAM)
	make_progress(summary,Rect2(86,43,477,20),levels.size(),completed.size())
	var card_height := 190.0+h*0.18
	var card_y := top+hero_height+95.0
	for i in range(3):
		var idx := i*4
		var kind: String = ["drawer","fridge","closet"][i]
		home_room(Rect2(24,card_y+float(i)*(card_height+12),672,card_height),kind,t(i+2),func(): show_levels(idx))
	var daily_y := card_y+3.0*card_height+39.0
	var daily_button := home_button(Rect2(46,daily_y,628,94),t(20),daily,"daily")
	var daily_visual: Control = daily_button.get_node("ButtonVisual")
	picture(daily_visual,"daily",Rect2(12,2,90,90))
	text_at(daily_visual,t(20),Rect2(112,0,452,94),33,CREAM)
	text_at(daily_visual,"›",Rect2(565,0,50,94),49,CREAM)
	var utility_y := top+1280+h-174.0
	home_utility(Rect2(40,utility_y,204,156),extra(1),show_settings,"settings")
	home_utility(Rect2(258,utility_y,204,156),t(15),show_language,"language")
	home_utility(Rect2(476,utility_y,204,156),t(16)+(" ✓" if sound_enabled else " ×"),toggle_sound,"sound")
	reveal_screen()

func sw(i: int) -> String:
	return str(SETTINGS_WORDS[locale][i])

func setting_button(parent: Control, rect: Rect2, name_text: String, value: String, callback: Callable) -> void:
	var b := premium_button(parent,rect,name_text,callback,"green_button","",25,false,false)
	b.set_meta("settings_option",true)
	var title := text_at(b,name_text,Rect2(10,6,rect.size.x-20,48),26,CREAM)
	var font := title.get_theme_font("font")
	var font_size := 26
	while font_size>18 and font.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>title.size.x-6:
		font_size -= 1
	title.add_theme_font_size_override("font_size",font_size)
	text_at(b,value,Rect2(10,55,rect.size.x-20,45),25,GOLD)

func setting_value(enabled: bool) -> String:
	return sw(6) if enabled else sw(7)

func change_setting(key: String) -> void:
	match key:
		"sound": sound_enabled = not sound_enabled
		"volume":
			volume_percent = 25 if volume_percent>=100 else volume_percent+25
			audio.volume_db = linear_to_db(float(volume_percent)/100.0)-9.0
			if sound_enabled: audio.play()
		"vibration":
			vibration_enabled = not vibration_enabled
			if vibration_enabled and OS.has_feature("mobile"): Input.vibrate_handheld(35)
		"shadows":
			shadows_enabled = not shadows_enabled
			if is_instance_valid(game_sun): game_sun.shadow_enabled = shadows_enabled
		"motion": reduced_motion = not reduced_motion
		"timer": timer_enabled = not timer_enabled
		"expert": expert_mode = not expert_mode
		"drag_assist": drag_assist = not drag_assist
		"placement_guide": placement_guide = not placement_guide
	save_progress()
	show_settings()

const ASSIST_WORDS = {
	"en":["Drag lift","Drop guide"],
	"ar":["رفع القطعة","دليل الوضع"],
	"pt_BR":["Elevar peça","Guia de encaixe"],
	"ru":["Подъём детали","Контур укладки"],
	"tr":["Parçayı kaldır","Yerleşim rehberi"]
}

func show_settings() -> void:
	mode = "home"
	clear_world()
	world.hide()
	clear_ui()
	home_scene_background()
	var p := plate(ui,Rect2(24,90-extra_height()*0.5,672,1060))
	text_at(p,extra(1),Rect2(20,20,632,78),42,INK)
	var names := [t(15),t(16),sw(0),sw(1),sw(2),sw(3),sw(4),sw(5),ASSIST_WORDS[locale][0],ASSIST_WORDS[locale][1]]
	var values := [{"en":"English","ar":"العربية","pt_BR":"Português","ru":"Русский","tr":"Türkçe"}[locale],setting_value(sound_enabled),str(volume_percent)+"%",setting_value(vibration_enabled),setting_value(shadows_enabled),setting_value(reduced_motion),setting_value(timer_enabled),setting_value(expert_mode),setting_value(drag_assist),setting_value(placement_guide)]
	var keys := ["language","sound","volume","vibration","shadows","motion","timer","expert","drag_assist","placement_guide"]
	for i in range(keys.size()):
		var key: String = keys[i]
		var action: Callable = show_language
		if key!="language": action = func(): change_setting(key)
		setting_button(p,Rect2(22+(i%2)*320,110+int(i/2)*132,308,120),str(names[i]),str(values[i]),action)
	var total := 0
	for value in best_stars.values(): total += clampi(int(value),0,3)
	text_at(p,extra(0)+"  %d / %d" % [completed.size(),levels.size()],Rect2(20,774,632,50),27,INK)
	text_at(p,sw(10)+"  %d / %d" % [total,levels.size()*3],Rect2(20,830,632,50),26,INK)
	if is_instance_valid(ads_bridge) and bool(ads_bridge.call("privacyRequired")):
		var privacy_label: String = {"en":"Privacy consent","ar":"موافقة الخصوصية","pt_BR":"Consentimento de privacidade","ru":"Конфиденциальность","tr":"Gizlilik onayı"}[locale]
		premium_button(p,Rect2(65,881,542,42),privacy_label,func(): ads_bridge.call("privacy",locale),"gold_button","",20)
	premium_button(p,Rect2(65,925,542,96),t(10),show_home)
	reveal_screen()

# A contiguous campaign frontier prevents skipping a missing stage.
# Existing completed levels from older saves remain replayable.
func is_level_unlocked(idx: int) -> bool:
	if idx<0 or idx>=levels.size():
		return false
	if completed.has(idx+1):
		return true
	for prior in range(1,idx+1):
		if not completed.has(prior):
			return false
	return true

func daily() -> void:
	var available: Array[int] = []
	for idx in range(levels.size()):
		if is_level_unlocked(idx):
			available.append(idx)
	if available.is_empty():
		return
	var day := Time.get_date_dict_from_system()
	var choice := (int(day.year)*372+int(day.month)*31+int(day.day))%available.size()
	start_level(available[choice])

func toggle_sound() -> void:
	sound_enabled = not sound_enabled
	save_progress()
	show_home()

func show_language() -> void:
	mode = "home"
	clear_world()
	world.hide()
	clear_ui()
	menu_background()
	var p := plate(ui,Rect2(45,373,630,697))
	text_at(p,t(15),Rect2(15,16,600,78),38,INK)
	var i := 0
	for lang in LANG:
		var code: String = lang
		var title: String = {"en":"English","ar":"العربية","pt_BR":"Português","ru":"Русский","tr":"Türkçe"}[lang]
		premium_button(p,Rect2(48,107+i*91,534,78),title,func(): choose_language(code),"gold_button" if locale==code else "green_button")
		i += 1
	premium_button(p,Rect2(48,575,534,87),t(25),show_home)
	reveal_screen()

func choose_language(code: String) -> void:
	locale = code
	save_progress()
	show_home()

# Room-specific level selector, using the same stable native hit targets as home.
func level_thumbnail(parent: Control, kind: String, rect: Rect2) -> void:
	var thumb := TextureRect.new()
	thumb.texture = icon_texture(kind)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(thumb)
	thumb.position = rect.position
	thumb.size = rect.size

func level_card(rect: Rect2, idx: int, kind: String) -> void:
	var data: Dictionary = levels[idx]
	var done: bool = completed.has(idx+1)
	var locked := not is_level_unlocked(idx)
	var title := t(5)+" %02d" % (idx+1)
	var b := home_button(rect,title,func(): start_level(idx),"level_locked" if locked else "level_"+kind)
	b.set_meta("level_card",idx)
	b.set_meta("level_locked",locked)
	b.disabled = locked
	if locked:
		b.tooltip_text = title+" — "+str(LEVEL_WORDS[locale][2])
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var visual: Control = b.get_node("ButtonVisual")
	var w := rect.size.x
	var h := rect.size.y
	text_at(visual,title,Rect2(14,12,w-28-(48 if done else 0),46),32,INK)
	var item_count: int = data.items.size()
	# One large preview and two smaller previews use the card's vertical space.
	var picture_h := minf(182.0,h-188.0)
	var picture_top := 62.0+(h-330.0)*0.16
	var second := picture_h*0.49
	level_thumbnail(visual,str(data.items[0].kind),Rect2(28,picture_top,picture_h,picture_h))
	level_thumbnail(visual,str(data.items[mini(2,item_count-1)].kind),Rect2(w-23-second,picture_top,second,second))
	level_thumbnail(visual,str(data.items[item_count-1].kind),Rect2(w-23-second,picture_top+picture_h-second,second,second))
	var info_y := h-116.0
	var dimensions := text_at(visual,"%d × %d" % [int(data.w),int(data.h)],Rect2(16,info_y,124,32),24,INK)
	dimensions.text_direction = Control.TEXT_DIRECTION_LTR
	var items_label := text_at(visual,"%s  %d" % [LEVEL_WORDS[locale][0],item_count],Rect2(145,info_y,w-160,32),23,INK)
	items_label.name = "LevelItemCount"
	if done:
		picture(visual,"star",Rect2(w-58,13,42,42))
	var action_y := h-80.0
	if locked:
		var lock_icon := TextureRect.new()
		lock_icon.name = "LevelLockIcon"
		lock_icon.texture = preload("res://assets/ui/level_lock.svg")
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.add_child(lock_icon)
		lock_icon.position = Vector2(38,action_y)
		lock_icon.size = Vector2(62,62)
		text_at(visual,str(LEVEL_WORDS[locale][2]),Rect2(107,action_y,w-122,62),26,INK)
	else:
		var launch := picture(visual,"play_button",Rect2(27,action_y-2,72,72))
		launch.name = "LevelPlayIcon"
		text_at(visual,t(23) if done else str(LEVEL_WORDS[locale][1]),Rect2(105,action_y,w-120,62),26,INK)

func show_levels(start: int) -> void:
	mode = "home"
	home_action_pending = false
	dragging = false
	dragging_from_inventory = false
	clear_world()
	world.hide()
	clear_ui()
	home_scene_background()
	var h := extra_height()
	var top := -h*0.5
	var group := clampi(int(start/4),0,2)
	var kind: String = ["drawer","fridge","closet"][group]
	var head := plate(ui,Rect2(24,top+20,672,185),"green_button")
	picture(head,kind,Rect2(19,18,150,150))
	text_at(head,t(group+2),Rect2(185,20,460,68),44,CREAM)
	var count := 0
	for j in range(4):
		if completed.has(group*4+j+1):
			count += 1
	text_at(head,extra(0),Rect2(185,91,235,39),26,CREAM)
	var count_label := text_at(head,"%d / 4" % count,Rect2(425,91,220,39),28,CREAM)
	count_label.name = "RoomProgressNumber"
	count_label.text_direction = Control.TEXT_DIRECTION_LTR
	make_progress(head,Rect2(220,139,390,22),4,count)
	for tab in range(3):
		var tab_kind: String = ["drawer","fridge","closet"][tab]
		var tab_start := tab*4
		var tab_button := home_button(Rect2(24+tab*226,top+220,220,96),t(tab+2),func(): show_levels(tab_start),tab_kind)
		tab_button.set_meta("room_tab",tab)
		var visual: Control = tab_button.get_node("ButtonVisual")
		text_at(visual,t(tab+2),Rect2(9,9,202,56),27,INK)
		if tab==group:
			var underline := ColorRect.new()
			underline.color = Color("226237")
			underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
			visual.add_child(underline)
			underline.position = Vector2(57,69)
			underline.size = Vector2(106,7)
	var card_height := 330.0+h*0.38
	var card_top := top+338.0
	for j in range(4):
		var x := 24.0+float(j%2)*344.0
		var y := card_top+float(int(j/2))*(card_height+16.0)
		level_card(Rect2(x,y,328,card_height),group*4+j,kind)
	var footer_y := top+1280.0+h-158.0
	var home_b := home_button(Rect2(32,footer_y,316,132),t(10),show_home,"utility")
	var home_v: Control = home_b.get_node("ButtonVisual")
	text_at(home_v,"‹",Rect2(15,8,55,108),53,CREAM)
	text_at(home_v,t(10),Rect2(65,8,235,108),29,CREAM)
	var daily_b := home_button(Rect2(372,footer_y,316,132),t(20),daily,"daily")
	var daily_v: Control = daily_b.get_node("ButtonVisual")
	picture(daily_v,"daily",Rect2(8,22,72,82))
	text_at(daily_v,t(20),Rect2(82,9,220,108),23,CREAM)
	reveal_screen()

# Gameplay-only controls: separate skin and glyph, same native hit areas.
func play_skin(kind: String, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = load("res://assets/ui/play_"+kind+".svg") as Texture2D
	result.modulate_color = tint
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		result.set_texture_margin(side,16.0)
		result.set_content_margin(side,0.0)
	return result

func play_control(parent: Control, rect: Rect2, title: String, action: Callable, kind: String, caption: bool = true) -> Button:
	var b := premium_button(parent,rect,title,action,"cream_tile","",22,false)
	b.set_meta("play_control",true)
	b.add_theme_stylebox_override("normal",play_skin("action"))
	b.add_theme_stylebox_override("hover",play_skin("action",Color(1.05,1.05,1.05)))
	b.add_theme_stylebox_override("pressed",play_skin("action",Color(0.80,0.86,0.80)))
	var glyph := TextureRect.new()
	glyph.name = "PlayGlyph"
	glyph.texture = load("res://assets/ui/play_icon_"+kind+".svg") as Texture2D
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(glyph)
	glyph.position = Vector2(10,10) if caption else Vector2(17,17)
	glyph.size = Vector2(50,50) if caption else Vector2(46,46)
	if caption:
		var label := text_at(b,title,Rect2(65,7,rect.size.x-75,rect.size.y-14),25,CREAM)
		label.name = "PlayCaption"
		var font := label.get_theme_font("font")
		var font_size := 25
		while font_size>20 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>label.size.x-4:
			font_size -= 1
		label.add_theme_font_size_override("font_size",font_size)
	return b

# Allocate spare portrait height to larger real item previews instead of clipping
# the width-limited 3D board. Keep the original compact geometry on 16:9 screens.
func ad_banner_reserve() -> float:
	if not is_instance_valid(ads_bridge): return 0.0
	var banner_px := float(ads_bridge.call("bannerHeightPx"))
	var window_height := float(DisplayServer.window_get_size().y)
	if banner_px <= 0.0 or window_height <= 0.0: return 0.0
	return ceilf(banner_px * get_viewport().get_visible_rect().size.y / window_height)

func play_ui_metrics() -> Vector3:
	var extra := extra_height()
	var rows := 1 if board.level.items.size()<=4 else 2
	var bonus := minf(64.0,extra*0.20) if rows==1 else minf(38.0,extra*0.12)
	var item_h := 74.0+bonus
	var header_h := 100.0+minf(40.0,extra*0.125)
	var tray_h := (212.0 if rows==1 else 294.0)+bonus*rows
	return Vector3(header_h,tray_h,item_h)

func start_level(idx: int) -> void:
	if not is_level_unlocked(idx): return
	cam.size = 8.3
	dragging_from_inventory = false
	level_index = idx
	mode = "play"
	selected = -1
	rotated = false
	dragging = false
	moves = 0
	elapsed_seconds = 0.0
	hints_used = 0
	hints_left = 0 if expert_mode else (3 if idx%4==0 else (2 if idx%4==1 else 1))
	actions.clear()
	clear_world()
	world.show()
	clear_ui()
	board = Board.new(levels[idx])
	build_world()
	var metrics := play_ui_metrics()
	item_card_height = metrics.z
	play_header = plate(ui,Rect2(16,8-extra_height()*0.5,688,metrics.x))
	play_header.add_theme_stylebox_override("panel",play_skin("panel"))
	play_header.name = "PlayHeader"
	play_control(play_header,Rect2(10,10,80,80),t(10),show_home,"home",false)
	play_control(play_header,Rect2(98,10,80,80),t(9),func(): start_level(level_index),"reset",false)
	text_at(play_header,t(5),Rect2(184,9,128,47),27,CREAM)
	var stage_number := text_at(play_header,"%02d / %02d" % [idx+1,levels.size()],Rect2(312,9,157,47),29,CREAM)
	stage_number.name = "StageNumber"
	stage_number.text_direction = Control.TEXT_DIRECTION_LTR
	progress = text_at(play_header,"",Rect2(184,55,285,38),23,CREAM)
	stage_bar = make_progress(play_header,Rect2(472,39,197,27),board.level.items.size(),0)
	play_timer = text_at(play_header,"00:00",Rect2(472,70,197,27),21,CREAM)
	play_timer.text_direction = Control.TEXT_DIRECTION_LTR
	play_timer.visible = timer_enabled
	if metrics.x>=130.0:
		var room_name := {"drawer":t(2),"fridge":t(3),"closet":t(4)}
		var room_caption := text_at(play_header,str(room_name[board.level.theme]),Rect2(184,96,472,metrics.x-101),21,CREAM)
		room_caption.name = "PlayRoomCaption"
	var tray_height := metrics.y
	var ad_reserve := ad_banner_reserve()
	play_tray = plate(ui,Rect2(16,1272.0+extra_height()*0.5-tray_height-ad_reserve,688,tray_height))
	play_tray.name = "PlayTray"
	play_tray.add_theme_stylebox_override("panel",play_skin("panel"))
	status = text_at(play_tray,t(6),Rect2(14,2,660,30),22,CREAM)
	inventory = Control.new()
	inventory.name = "ItemTray"
	inventory.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_tray.add_child(inventory)
	inventory.position = Vector2(14,30)
	inventory.size = Vector2(660,item_card_height+8 if board.level.items.size()<=4 else item_card_height*2+12)
	var bottom_y := tray_height-74.0
	play_control(play_tray,Rect2(12,bottom_y,213,68),t(7),rotate_selected,"rotate")
	play_control(play_tray,Rect2(237,bottom_y,213,68),t(8),return_selected,"return")
	play_control(play_tray,Rect2(462,bottom_y,213,68),t(17),show_hint,"hint")
	status.text = t(6)+"  ·  "+sw(8)+": "+str(hints_left)
	refresh_inventory()
	if ad_reserve > 0.0: ads_bridge.call("showBanner",true)
	fit_play_area.call_deferred()
	finish_play_layout.call_deferred()
	reveal_screen(true)

func finish_play_layout() -> void:
	await get_tree().process_frame
	if mode in ["play","win"]:
		fit_play_area()

func board_origin() -> Vector3:
	return Vector3(-float(board.level.w)*0.5,0,-float(board.level.h)*0.5)

# -------- Real 3D, new materials and frame; same board cells and zone logic --------
func material_skin(key: String, color: Color, stage: bool = false, metallic: float = 0.0) -> StandardMaterial3D:
	var id := key+color.to_html()
	if surface_materials.has(id):
		return surface_materials[id]
	var mat3 := StandardMaterial3D.new()
	mat3.albedo_color = color
	mat3.roughness = 0.58 if stage else 0.68
	mat3.metallic = metallic
	var maps: Dictionary = surface_manifest.get(str(level_index+1),{})
	if stage and not maps.is_empty():
		var diff: String = maps.get("diffuse","")
		var normal: String = maps.get("normal","")
		var rough: String = maps.get("rough","")
		if not diff.is_empty() and ResourceLoader.exists(diff):
			mat3.albedo_texture = load(diff) as Texture2D
		if not normal.is_empty() and ResourceLoader.exists(normal):
			mat3.normal_enabled = true
			mat3.normal_texture = load(normal) as Texture2D
			mat3.normal_scale = 0.46
		if not rough.is_empty() and ResourceLoader.exists(rough):
			mat3.roughness_texture = load(rough) as Texture2D
			mat3.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if key == "backdrop":
		mat3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat3.albedo_texture = load("res://assets/ui/play_ground_"+str(board.level.theme)+".svg") as Texture2D
	elif key.begins_with("cell_"):
		mat3.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat3.normal_enabled = false
		# Grid surfaces must receive shadows, but not inherit glossy stage maps.
		# Use a matte material with controlled albedo for bright fridge enamel.
		mat3.roughness_texture = null
		mat3.roughness = 1.0
		mat3.metallic_specular = 0.0
		if key == "cell_enamel":
			mat3.albedo_color = color.darkened(0.17)
		var cell_art := {"cell_wood":"wood","cell_enamel":"enamel","cell_fabric":"fabric"}
		mat3.albedo_texture = load("res://assets/ui/play_cell_"+str(cell_art.get(key,"wood"))+".svg") as Texture2D
		mat3.roughness = 0.95
	if mat3.albedo_texture == null and key == "wood":
		mat3.albedo_texture = premium_texture("wood_grain")
	mat3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	surface_materials[id] = mat3
	return mat3

# Chamfered solid geometry, with exact original exterior dimensions.
var frame_mesh_cache: Dictionary = {}

func chamfer_face(surface: SurfaceTool, points: Array[Vector3], normal: Vector3) -> void:
	if (points[1]-points[0]).cross(points[2]-points[0]).dot(normal)>0:
		points.reverse()
	for j in range(1,points.size()-1):
		for idx in [0,j,j+1]:
			var p: Vector3 = points[idx]
			surface.set_normal(normal)
			var uv := Vector2(p.x,p.z)
			if absf(normal.y)<0.5:
				uv = Vector2(p.z if absf(normal.x)>absf(normal.z) else p.x,p.y)
			surface.set_uv(uv)
			surface.add_vertex(p)

func chamfered_box(size3: Vector3, amount: float) -> ArrayMesh:
	var bevel := minf(amount,minf(size3.x,minf(size3.y,size3.z))*0.24)
	var key := str(size3)+":"+str(bevel)
	if frame_mesh_cache.has(key): return frame_mesh_cache[key]
	var extent := size3*0.5
	var inset := extent-Vector3.ONE*bevel
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in range(3):
		var u := (axis+1)%3
		var v := (axis+2)%3
		for sign_value in [-1.0,1.0]:
			var normal := Vector3.ZERO
			normal[axis] = sign_value
			var face: Array[Vector3] = []
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var p := Vector3.ZERO
				p[axis] = extent[axis]*sign_value
				p[u] = inset[u]*corner.x
				p[v] = inset[v]*corner.y
				face.append(p)
			chamfer_face(surface,face,normal)
	for axis in range(3):
		var u := (axis+1)%3
		var v := (axis+2)%3
		for sign_u in [-1.0,1.0]:
			for sign_v in [-1.0,1.0]:
				var edge: Array[Vector3] = []
				for end_sign in [-1.0,1.0]:
					var p := Vector3.ZERO
					p[axis] = end_sign*inset[axis]
					p[u] = sign_u*extent[u]
					p[v] = sign_v*inset[v]
					edge.append(p)
				for end_sign in [1.0,-1.0]:
					var p := Vector3.ZERO
					p[axis] = end_sign*inset[axis]
					p[u] = sign_u*inset[u]
					p[v] = sign_v*extent[v]
					edge.append(p)
				var normal := Vector3.ZERO
				normal[u] = sign_u
				normal[v] = sign_v
				chamfer_face(surface,edge,normal.normalized())
	for x in [-1.0,1.0]:
		for y in [-1.0,1.0]:
			for z in [-1.0,1.0]:
				var direction := Vector3(x,y,z)
				var corners: Array[Vector3] = []
				for axis in range(3):
					var p := inset*direction
					p[axis] = extent[axis]*direction[axis]
					corners.append(p)
				chamfer_face(surface,corners,direction.normalized())
	var result := surface.commit()
	frame_mesh_cache[key] = result
	return result

func skin_box(pos: Vector3, size3: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var shape: Mesh
	if size3.y>0.10:
		shape = chamfered_box(size3,0.045)
	else:
		var flat := BoxMesh.new()
		flat.size = size3
		shape = flat
	var b := mesh(world,shape,pos,Color.WHITE)
	b.material_override = material
	return b

func build_world() -> void:
	var w := float(board.level.w)
	var h := float(board.level.h)
	var room: String = board.level.theme
	var frame_color: Color = {"drawer":Color("c8aa82"),"fridge":Color("91b7bd"),"closet":Color("b58c70")}[room]
	var wood := material_skin("enamel" if room=="fridge" else "wood",frame_color,room=="drawer")
	wood.roughness = 0.82
	wood.metallic_specular = 0.20
	var rim := material_skin("rim",{"drawer":Color("89643f"),"fridge":Color("57838b"),"closet":Color("785642")}[room])
	rim.roughness = 0.74
	rim.metallic_specular = 0.22
	var floor_mat := material_skin("backdrop",Color.WHITE)
	var brass := material_skin("brass",Color("d8ad60"),false,0.72)
	var base_mat := material_skin("base",frame_color.darkened(0.12),false)
	# A separate large 3D surface grounds the drawer; no 2D screenshot covers the play area.
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(13,13)
	var ground := mesh(world,floor_mesh,Vector3(0,-0.69,0),Color.WHITE)
	ground.material_override = floor_mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin_box(Vector3(0,-0.37,0),Vector3(w+0.62,0.42,h+0.62),base_mat)
	skin_box(Vector3(0,-0.17,0),Vector3(w+0.44,0.28,h+0.44),wood)
	for y in range(int(h)):
		for x in range(int(w)):
			var zone: String = board.level.zones[y][x]
			var color: Color = {"drawer":Color("cbb58f"),"fridge":Color("c7e0dd"),"closet":Color("cbb09d")}[room] if zone=="." else (Color("83aa90") if zone=="A" else Color("c08c78"))
			var cell := skin_box(board_origin()+Vector3(x+0.5,-0.015,y+0.5),Vector3(0.976,0.075,0.976),material_skin("cell_"+("wood" if room=="drawer" else "fabric" if room=="closet" else "enamel"),color,room!="drawer" and zone=="."))
			cell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [-h/2-0.12,h/2+0.12]:
		skin_box(Vector3(0,0.17,z),Vector3(w+0.5,0.44,0.2),wood)
		skin_box(Vector3(0,0.402,z),Vector3(w+0.5,0.055,0.215),rim)
	for x in [-w/2-0.12,w/2+0.12]:
		skin_box(Vector3(x,0.17,0),Vector3(0.2,0.44,h),wood)
		skin_box(Vector3(x,0.402,0),Vector3(0.215,0.055,h),rim)
	if room=="fridge":
		skin_box(Vector3(0,0.29,-h/2-0.12),Vector3(w+0.5,0.55,0.18),rim)
		skin_box(Vector3(0,0.57,-h/2-0.12),Vector3(w+0.46,0.035,0.18),material_skin("cold_trim",Color("8ad3d8")))
	elif room=="closet":
		skin_box(Vector3(0,0.29,-h/2-0.12),Vector3(w+0.5,0.55,0.18),wood)
		skin_box(Vector3(0,0.58,-h/2-0.12),Vector3(w+0.38,0.09,0.09),brass)
	# Brass drawer handle with two mounts. Real 3D geometry, not a UI image.
	var handle_z := h/2+0.27
	for x in [-0.48,0.48]:
		skin_box(Vector3(x,-0.15,handle_z-0.03),Vector3(0.13,0.17,0.13),brass)
	var handle := cylinder(world,Vector3(0,-0.15,handle_z),0.065,1.10,Color("d8ad60"))
	handle.rotation_degrees.z = 90
	handle.material_override = brass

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
	var body := Node3D.new()
	n.add_child(body)
	var base_size := Vector2(float(sz.y),float(sz.x)) if turn else Vector2(sz)
	if turn:
		body.rotation.y = PI/2.0
	var height_limit := 1.02 if str(item.kind) in ["milk","juice","jar","cup","bag","fruit"] else 0.90
	var fitted := assets.attach(str(item.kind),body,base_size*0.98,height_limit)
	if fitted != null:
		body.position.y = 0.015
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
	if inventory_buttons.size()==board.level.items.size():
		update_inventory()
		return
	for child in inventory.get_children():
		inventory.remove_child(child)
		child.queue_free()
	inventory_buttons.clear()
	for i in range(board.level.items.size()):
		var id := i
		var item: Dictionary = board.level.items[i]
		var x := float(i%4)*166.0
		var y := float(int(i/4))*(item_card_height+4.0)
		var b := premium_button(inventory,Rect2(x,y,162,item_card_height),"",func(): pass,"cream_tile","",17,false,false)
		b.name = "Piece_%d" % id
		var image := TextureRect.new()
		image.name = "RealItemPreview"
		image.texture = icon_texture(str(item.kind))
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(image)
		image.position = Vector2(3,2)
		image.size = Vector2(119,item_card_height-4.0)
		var caption := text_at(b,"",Rect2(121,(item_card_height-58.0)*0.5,39,58),17,INK)
		caption.text_direction = Control.TEXT_DIRECTION_LTR
		caption.name = "Caption"
		inventory_buttons[i] = b
	update_inventory()

func update_inventory() -> void:
	for id in inventory_buttons:
		var b: Button = inventory_buttons[id]
		var turn: bool = rotated if selected==id else (board.placed[id].rot if board.placed.has(id) else false)
		var sz: Vector2i = board.size_of(id,turn)
		var zone: String = board.level.items[id].zone
		b.text = "%d×%d" % [sz.x,sz.y] + ("\n"+zone if zone!="." else "") + (" ✓" if board.placed.has(id) else "")
		var caption: Label = b.get_node("Caption")
		caption.text = b.text
		caption.add_theme_color_override("font_color",Color("226044") if zone=="A" else (Color("8d3c2a") if zone=="B" else INK))
		var art := "gold_tile" if selected==id else "cream_tile"
		set_button_skin(b,art,18.0)
		b.add_theme_stylebox_override("normal",play_skin("item_selected" if selected==id else "item"))
		b.add_theme_stylebox_override("hover",play_skin("item_selected" if selected==id else "item"))
		b.add_theme_stylebox_override("pressed",play_skin("item_selected"))
		var item_image: TextureRect = b.get_node("RealItemPreview")
		item_image.modulate = Color(0.68,0.78,0.72) if board.placed.has(id) and selected!=id else Color.WHITE
	progress.text = str(LEVEL_WORDS[locale][0])+"  "+"\u2066%d / %d   ·   %d\u2069" % [board.placed.size(),board.level.items.size(),moves]
	if is_instance_valid(stage_bar):
		stage_bar.value = board.placed.size()

func begin_inventory_drag(id: int, pointer: Vector2) -> void:
	if mode!="play" or drop_pending or dragging or dragging_from_inventory: return
	select_piece(id)
	dragging_from_inventory = true
	inventory_start = pointer
	inventory_moved = false
	drag_anchor = Vector2i.ZERO
	var sz: Vector2i = board.size_of(id,rotated)
	grab_offset = Vector2(sz)*0.5

func drag_pointer(screen: Vector2) -> Vector2:
	# Lift new items above the finger; preserve the exact grab point on the board.
	return screen-Vector2(0,DRAG_LIFT_PX) if dragging_from_inventory and drag_assist else screen

func drag_origin(screen: Vector2) -> Vector2:
	var p := world_point(drag_pointer(screen))-board_origin()
	return Vector2(p.x,p.z)-grab_offset

func drag_cell(screen: Vector2) -> Vector2i:
	var origin := drag_origin(screen)
	return Vector2i(roundi(origin.x),roundi(origin.y))

func cancel_drag() -> void:
	dragging = false
	dragging_from_inventory = false
	inventory_moved = false
	release_id = -1
	remove_preview()

func commit_drag(cell: Vector2i, id: int, turn: bool, generation: int) -> void:
	if generation!=play_generation: return
	drop_pending = false
	if mode!="play" or selected!=id or rotated!=turn:
		release_id = -1
		return
	place_at(cell)

func _input(event: InputEvent) -> void:
	if mode!="play" or drop_pending: return
	# Godot converts primary Android touch to mouse input. One path handles both
	# mouse and touch without duplicate placements. The native GUI still sees events.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if dragging or dragging_from_inventory: return
		for id in inventory_buttons:
			var button: Button = inventory_buttons[id]
			if button.get_global_rect().has_point(event.position):
				begin_inventory_drag(int(id),event.position)
				return
	if not (dragging or dragging_from_inventory): return
	if event is InputEventMouseMotion:
		if dragging_from_inventory and event.position.distance_to(inventory_start)>DRAG_THRESHOLD_PX:
			inventory_moved = true
		if dragging or inventory_moved:
			show_drag_preview(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		var should_place := dragging or inventory_moved
		var target := drag_cell(event.position)
		var inside := play_area().has_point(event.position) and play_area().has_point(drag_pointer(event.position))
		var id := selected
		var turn := rotated
		release_id = -1
		if should_place and inside and board.accepts(id,target,turn) and is_instance_valid(preview):
			release_id = id
			release_position = preview.position
		dragging = false
		dragging_from_inventory = false
		inventory_moved = false
		remove_preview()
		if should_place and inside:
			drop_pending = true
			commit_drag.call_deferred(target,id,turn,play_generation)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		if mode=="play" and (dragging or dragging_from_inventory):
			cancel_drag()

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
		if is_instance_valid(existing) and previous_turn == p.rot and existing.position.distance_to(pos)<0.002 and release_id!=id:
			continue
		if settle_tweens.has(id):
			settle_tweens[id].kill()
			settle_tweens.erase(id)
		var start := pos+Vector3(0,0.30,0)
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
		if release_id==id:
			existing.position = release_position+Vector3(0,0.19,0)
			release_id = -1
		piece_rotations[id] = p.rot
		var tw := existing.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(existing,"position",pos,0.19)
		tw.parallel().tween_property(existing,"rotation:y",0.0,0.19)
		settle_tweens[id] = tw

func world_point(screen: Vector2) -> Vector3:
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	if abs(direction.y) < 0.001: return Vector3(-100,0.08,-100)
	return origin+direction*((0.08-origin.y)/direction.y)

func cell_at(screen: Vector2) -> Vector2i:
	var point := world_point(screen)-board_origin()
	return Vector2i(floori(point.x),floori(point.z))

func show_drag_preview(screen: Vector2) -> void:
	if selected<0: return
	if not play_area().has_point(screen) or not play_area().has_point(drag_pointer(screen)):
		remove_preview()
		return
	var origin := drag_origin(screen)
	var sz: Vector2i = board.size_of(selected,rotated)
	var follow := board_origin()+Vector3(origin.x+sz.x*0.5,0.095,origin.y+sz.y*0.5)
	show_preview(drag_cell(screen),follow)

func _unhandled_input(event: InputEvent) -> void:
	if mode!="play" or drop_pending or dragging_from_inventory or dragging: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if not play_area().has_point(event.position): return
		var cell := cell_at(event.position)
		if not Rect2i(Vector2i.ZERO,Vector2i(int(board.level.w),int(board.level.h))).has_point(cell): return
		var p := world_point(event.position)-board_origin()
		drag_anchor = Vector2i.ZERO
		# If there is no new item selected, the touched placed piece owns the drag.
		if selected<0 or board.placed.has(selected):
			for id in board.placed:
				var placed: Dictionary = board.placed[id]
				if Rect2i(placed.pos,board.size_of(id,placed.rot)).has_point(cell):
					select_piece(id)
					drag_anchor = cell-Vector2i(placed.pos)
					grab_offset = Vector2(p.x,p.z)-Vector2(placed.pos)
					dragging = true
					show_drag_preview(event.position)
					return
		if selected<0: return
		# Tap-to-place keeps the existing top-left grid semantics.
		grab_offset = Vector2(p.x,p.z)-Vector2(cell)
		dragging = true
		show_drag_preview(event.position)

func remove_preview() -> void:
	last_preview_id = -1
	marker_edges.clear()
	if is_instance_valid(preview):
		world.remove_child(preview)
		preview.queue_free()
	if is_instance_valid(preview_marker):
		world.remove_child(preview_marker)
		preview_marker.queue_free()
	if hidden_piece>=0 and pieces.has(hidden_piece) and is_instance_valid(pieces[hidden_piece]):
		pieces[hidden_piece].show()
	hidden_piece = -1
	preview = null
	preview_model = null
	preview_marker = null

func show_preview(cell: Vector2i, free_position: Vector3 = Vector3(INF,INF,INF)) -> void:
	if selected < 0 or cell.x < -1 or cell.y < -1 or cell.x > int(board.level.w) or cell.y > int(board.level.h):
		remove_preview()
		return
	var sz: Vector2i = board.size_of(selected,rotated)
	var valid := board.accepts(selected,cell,rotated)
	var color := Color("63d59c") if valid else Color("e77f72")
	var center := board_origin()+Vector3(cell.x+sz.x*0.5,0.095,cell.y+sz.y*0.5)
	if last_preview_id!=selected or last_preview_rot!=rotated or not is_instance_valid(preview):
		remove_preview()
		preview = Node3D.new()
		world.add_child(preview)
		preview.position = center if not free_position.is_finite() else free_position
		preview_marker = box(world,center,Vector3(sz.x-0.08,0.025,sz.y-0.08),color)
		preview_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var width := float(sz.x)-0.08
		var depth := float(sz.y)-0.08
		for sign_value in [-1.0,1.0]:
			marker_edges.append(box(preview_marker,Vector3(0,0.022,sign_value*depth*0.5),Vector3(width+0.055,0.035,0.055),color))
			marker_edges.append(box(preview_marker,Vector3(sign_value*width*0.5,0.022,0),Vector3(0.055,0.035,depth),color))
		for edge in marker_edges:
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		preview_model = model(preview,board.level.items[selected],sz,Vector3(0,0.19,0),rotated)
		if pieces.has(selected) and is_instance_valid(pieces[selected]):
			hidden_piece = selected
			pieces[selected].hide()
	last_preview_id = selected
	last_preview_cell = cell
	last_preview_rot = rotated
	preview_target = center if not free_position.is_finite() else free_position
	preview_valid = valid
	preview_marker.position = center
	preview_marker.material_override = placement_material(valid,false)
	# Disable only the guide, not the 3D preview or collision validation.
	preview_marker.visible = placement_guide
	for edge in marker_edges:
		edge.material_override = placement_material(valid,true)

func placement_material(valid: bool, border: bool) -> StandardMaterial3D:
	var key := "drop_%s_%s" % [str(valid),str(border)]
	if materials.has(key): return materials[key]
	var material := StandardMaterial3D.new()
	var tint := Color("44e9a0") if valid else Color("ff6d68")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not border:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.a = 0.36
	material.albedo_color = tint
	materials[key] = material
	return material

func place_at(cell: Vector2i) -> void:
	if mode != "play" or selected < 0: return
	if not board.put(selected,cell,rotated):
		release_id = -1
		status.text = t(18)
		return
	moves += 1
	actions.append({"id":selected,"x":cell.x,"y":cell.y,"rot":rotated})
	if sound_enabled: audio.play()
	if vibration_enabled and OS.has_feature("mobile"): Input.vibrate_handheld(22)
	selected = -1
	rotated = false
	if is_instance_valid(hint_node):
		world.remove_child(hint_node)
		hint_node.queue_free()
		hint_node = null
	render_pieces()
	refresh_inventory()
	status.text = t(6)+"  ·  "+sw(8)+": "+str(hints_left)
	if board.complete(): win()

func show_hint() -> void:
	if mode!="play" or hints_left<=0:
		if is_instance_valid(status): status.text = sw(9)
		return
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
			hints_left -= 1
			hints_used += 1
			status.text = t(17)+"  #%d  ·  " % (id+1)+sw(8)+": "+str(hints_left)
			return

func win() -> void:
	if mode!="play" or board==null or not board.complete(): return
	mode = "win"
	if not completed.has(level_index+1): completed.append(level_index+1)
	var rating := 3 if hints_used==0 and moves<=board.level.items.size()+1 else (2 if hints_used<=1 and moves<=board.level.items.size()+4 else 1)
	var score_key := str(level_index+1)
	best_stars[score_key] = maxi(int(best_stars.get(score_key,0)),rating)
	save_progress()
	var f := FileAccess.open("user://last_replay.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"level":level_index+1,"actions":actions}))
	clear_ui()
	play_header = plate(ui,Rect2(18,17-extra_height()*0.5,684,226),"green_button")
	play_header.name = "WinHeader"
	picture(play_header,"medal",Rect2(15,8,110,136))
	text_at(play_header,t(11),Rect2(125,14,535,76),36,CREAM)
	text_at(play_header,"%s %02d  ·  %d" % [t(5),level_index+1,moves],Rect2(127,89,528,38),25,CREAM)
	for i in range(3):
		var star := picture(play_header,"star",Rect2(194+i*104,133,92,86))
		star.pivot_offset = star.size*0.5
		if i>=rating: star.modulate = Color(0.38,0.43,0.38)
		if reduced_motion: continue
		star.scale = Vector2.ZERO
		var tw := star.create_tween()
		tw.tween_interval(float(i)*0.095)
		motion_tweens.add_appear(tw,star,{"duration":0.42})
	var celebration := Node2D.new()
	ui.add_child(celebration)
	celebration.position = Vector2(360,290)
	if not reduced_motion: motion_confetti.burst(celebration)
	var ad_reserve := ad_banner_reserve()
	if is_instance_valid(ads_bridge):
		ads_bridge.call("stageCompleted")
		if ad_reserve > 0.0: ads_bridge.call("showBanner",true)
	play_tray = plate(ui,Rect2(18,961+extra_height()*0.5-ad_reserve,684,303))
	play_tray.name = "WinTray"
	text_at(play_tray,extra(0)+"  %02d / %02d" % [completed.size(),levels.size()],Rect2(14,8,656,42),27,INK)
	make_progress(play_tray,Rect2(73,57,538,24),levels.size(),completed.size())
	premium_button(play_tray,Rect2(27,92,630,71),t(21),func(): DisplayServer.clipboard_set("Tidyvanta TV1-%02d" % (level_index+1)),"gold_button",t(14)+"  TV1-%02d" % (level_index+1),25)
	toolbar_button(play_tray,Rect2(16,180,174,105),t(10),show_home,"home")
	toolbar_button(play_tray,Rect2(202,180,174,105),t(23),func(): start_level(level_index),"reset")
	premium_button(play_tray,Rect2(388,181,280,104),t(12) if level_index<levels.size()-1 and is_level_unlocked(level_index+1) else t(10),next_level,"gold_button","",32)
	fit_play_area.call_deferred()
	finish_play_layout.call_deferred()

func next_level() -> void:
	if is_instance_valid(ads_bridge) and mode=="win":
		if ad_next_pending: return
		ad_next_pending = true
		ads_bridge.call("requestNext")
		return
	_advance_level()

func _ad_next_ready() -> void:
	if ad_next_pending and mode=="win":
		ad_next_pending = false
		_advance_level()

func _advance_level() -> void:
	if level_index < levels.size()-1 and is_level_unlocked(level_index+1): start_level(level_index+1)
	else: show_home()
