extends Node3D
## دنیای سه‌بعدی: زمین، ساختمان‌ها، بازیکنان، NPCها، دوربین، ورودی و حالت ساخت.
## منطق بازی اینجا نیست؛ فقط درخواست می‌فرستد و وضعیت سرور را نشان می‌دهد.

const Boat = preload("res://scripts/shared/boat.gd")
const FWConst = preload("res://scripts/core/const.gd")
const Blueprints = preload("res://scripts/server/blueprints.gd")
const InteriorMesh = preload("res://scripts/client/interior_mesh.gd")
const Placement = preload("res://scripts/shared/placement.gd")
const Civ = preload("res://scripts/server/civ.gd")
const Loc = preload("res://scripts/client/loc.gd")
const Sfx = preload("res://scripts/client/sfx.gd")
const MeshBuilder = preload("res://scripts/client/mesh_builder.gd")
const BuildingMesh = preload("res://scripts/client/building_mesh.gd")
const Avatar = preload("res://scripts/client/avatar.gd")
const Cosmetics = preload("res://scripts/shared/cosmetics.gd")
const VehicleSkins = preload("res://scripts/shared/vehicle_skins.gd")
const ClientSettings = preload("res://scripts/client/settings.gd")
const CameraRig = preload("res://scripts/client/camera_rig.gd")
const Streamer = preload("res://scripts/client/terrain_streamer.gd")
const BlockView = preload("res://scripts/client/block_view.gd")
const MineView = preload("res://scripts/client/mine_view.gd")
const VillageView = preload("res://scripts/client/village_view.gd")
const Mine = preload("res://scripts/shared/mine.gd")
const Gravity = preload("res://scripts/shared/gravity.gd")
const RailNetwork = preload("res://scripts/shared/rail_network.gd")
const Arenas = preload("res://scripts/server/arenas.gd")

signal building_tapped(id: int)
signal npc_tapped(id: int)
signal rocket_tapped
signal rocket_far
signal ghost_changed(error: String)
signal mode_changed(new_mode: String)
signal tool_changed
signal fly_changed(on: bool)
signal perspective_changed

const HEIGHTS := {"house": 4.4, "shop": 4.0, "farm": 1.3, "road": 0.2, "well": 2.5, "bakery": 4.4, "coop": 2.6, "barn": 4.0}

var client
var world
var cam
var streamer
var sun: DirectionalLight3D
var env: Environment
var _rain: CPUParticles3D
var _motes: CPUParticles3D
var _is_daytime := true
## داخل ساختمان: اتاق بالای آسمان شهر ساخته می‌شود تا با زمین و آب قاطی نشود.
var inside_id: int = 0
var _furn_mesh: MeshInstance3D
var _interior: Node3D
var _interior_origin: Vector3 = Vector3(FWConst.CITY_SIZE * 0.5, 200.0, FWConst.CITY_SIZE * 0.5)
var _outside_pos: Vector3 = Vector3.ZERO
var sky_mat: ProceduralSkyMaterial
var water: MeshInstance3D
var my_avatar
var avatars: Dictionary = {}
var npc_avatars: Dictionary = {}
var god_kind: String = ""
var god_nodes: Dictionary = {}
var coin_nodes: Array = []
var obs_nodes: Array = []      # موانع متحرک پارکور (پروتکل ۳۹)
var _obs_mesh: ArrayMesh
var _ball_node: MeshInstance3D   # توپ فوتبال بازی‌ساز (پروتکل ۴۲)
var _ball_mesh: ArrayMesh
var foe_nodes: Array = []      # دشمن‌های مبارزه و بقا (پروتکل ۴۳)
var _foe_mesh: ArrayMesh
var wild_nodes: Dictionary = {}   # دشمنان وحشی جهان (پروتکل ۴۷): شناسه ← گره
var _wild_meshes: Dictionary = {}
var train_nodes: Array = []   # برای هر خط ریل: [گرهٔ لوکوموتیو، گره‌های واگن‌ها...]
var _train_line_count: int = -1
var _train_mesh_loco: ArrayMesh
var _train_mesh_wagon: ArrayMesh
var race_nodes: Array = []
var _race_mesh_next: ArrayMesh
var _race_mesh_other: ArrayMesh
var _flash: float = 0.0   # برق طوفان؛ سریع محو می‌شود
var _coin_mesh: ArrayMesh
var _beacon_mesh: ArrayMesh   # ستون نورانی بلند برای هدف بعدی (پارکور و آخرین سکه‌ها)
var _god_meshes: Dictionary = {}
var _god_mat: StandardMaterial3D
var building_nodes: Dictionary = {}
var mode: String = "life"
var my_pos: Vector3 = Vector3.ZERO
var ai_markers: bool = false   # نشانگر کار فعلی بالای سر شخصیت‌های مستقل (HUD برای ناظر روشن می‌کند)
var follow_npc_id: int = -1   # دوربین دنبال این شخصیت مستقل است (-1 = خاموش)؛ با حرکت بازیکن لغو می‌شود
var my_yaw: float = 0.0
var joy: Vector2 = Vector2.ZERO
# پرواز خلاقانه: my_alt ارتفاع بالای زمین است؛ my_pos همیشه روی زمین می‌ماند.
var _nfire_nodes: Dictionary = {}
var flying: bool = false
var hopping: bool = false  # پرش با جاذبهٔ اقلیم (ماه: بلندتر)
var _hop_vy: float = 0.0
var _hop_acc: float = 0.0
var my_alt: float = 0.0
var fly_vert: float = 0.0  # دکمه‌های HUD: +۱ بالا، −۱ پایین
var _landing: bool = false
var _alt_sent: float = 0.0
var _alt_acc: float = 0.0
var joy_active: bool = false
var joy_origin: Vector2 = Vector2.ZERO
var joy_zone: Rect2 = Rect2()
var build_type: String = ""
## حالت چکش (FWConst.BUILD_MODES): single = تک‌بلوک؛ بقیه دو لمس (دو گوشه) می‌خواهند.
var build_mode: String = "single"
var region_a: Vector3i = Vector3i.ZERO
var region_has_a: bool = false
var clipboard: PackedInt32Array = PackedInt32Array()
var paste_pending: bool = false        # پیش‌نمایش چسباندن نشان داده شده؛ لمس دوباره همان‌جا تأیید است
var paste_cell: Vector3i = Vector3i.ZERO
var _paste_ghost: MeshInstance3D
var ghost_cell: Vector2i = Vector2i(-1, -1)
var ghost_err: String = "not_ready"
var is_over_ui: Callable = func(_p): return false
## ابزار دست در حالت زندگی: hand | axe | pickaxe | shovel | hammer | brush
const LONG_PRESS_MS := 450
var first_person: bool = false
var tool: String = "hand"
var block_type: String = "wood"
var paint_color: int = 0
var block_view
var mine_view
var village_view
var quality: int = 1

var _ghost: MeshInstance3D
var _bmat: StandardMaterial3D
var _time: float = 8.0 * 3600.0
var _send_acc: float = 0.0
var _last_sent: Vector2 = Vector2(-9999, -9999)
var _touches: Dictionary = {}
var _joy_touch: int = -1
var _pinch_dist: float = 0.0
var _mouse_left: Dictionary = {}
var _label_acc: float = 0.0
var _built_initial: bool = false


func setup(game_client, quality_level: int) -> void:
	client = game_client
	world = client.mirror.world
	quality = quality_level
	_bmat = MeshBuilder.material()
	_setup_environment()
	streamer = Streamer.new()
	streamer.name = "Terrain"
	add_child(streamer)
	streamer.is_depleted = func(k: String) -> bool: return client.mirror.depleted.has(k)
	streamer.setup(world, _radius_for_quality())
	block_view = BlockView.new()
	block_view.name = "Blocks"
	add_child(block_view)
	block_view.setup(client)
	mine_view = MineView.new()
	mine_view.name = "Mines"
	add_child(mine_view)
	mine_view.setup(world)
	village_view = VillageView.new()
	village_view.name = "Villages"
	add_child(village_view)
	village_view.setup(world)
	client.mine_changed.connect(_on_mine_changed)
	client.mine_node_changed.connect(func(idx: int, alive: bool): mine_view.set_node_alive(idx, alive))
	client.resource_changed.connect(func(rx: int, rz: int, _alive: bool): streamer.refresh_resource(rx, rz))
	client.terrain_changed.connect(streamer.invalidate_area)
	client.god_changed.connect(_sync_god)
	client.fire_changed.connect(_sync_nfire)
	client.minigame_changed.connect(_sync_coins)
	client.wild_changed.connect(_sync_wild)
	client.arenas_changed.connect(_sync_arenas)
	client.civ_changed.connect(_sync_civ)
	client.arenas_changed.connect(_sync_props)
	client.minigame_changed.connect(_sync_props)
	client.race_changed.connect(_sync_race)
	client.boat_changed.connect(func(): my_avatar.set_boat(client.boating))
	client.horse_changed.connect(func(): my_avatar.set_horse(client.mounted))
	client.train_changed.connect(func(): _hop_vy = 0.0; hopping = false)
	client.car_changed.connect(func(): my_avatar.set_car(client.driving))
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)
	cam.setup(world)
	_setup_water()
	my_pos = Vector3(client.spawn.x, client.mirror.ground_height(client.spawn.x, client.spawn.y), client.spawn.y)
	my_avatar = Avatar.new()
	add_child(my_avatar)
	my_avatar.setup(client.my_name, Avatar.color_for(client.my_name), false, Cosmetics.sanitize(ClientSettings.get_value("look", {})))
	my_avatar.vehicle_look = VehicleSkins.sanitize(ClientSettings.get_value("vehicle_look", {}))
	train_look = my_avatar.vehicle_look
	my_avatar.teleport_to(my_pos)
	my_avatar.label.modulate = Color("ffe9a6")
	cam.set_life_focus(my_pos)
	cam.snap(cam.focus)
	streamer.update_focus(my_pos)
	for id in client.mirror.buildings:
		_spawn_building(client.mirror.buildings[id], false)
	_built_initial = true
	client.snapshot_received.connect(_on_snapshot)
	client.building_added.connect(func(b): _spawn_building(b, true))
	client.building_removed.connect(_remove_building)
	client.stocks_changed.connect(_refresh_stock_labels)
	client.teleported.connect(_on_teleported)
	client.inside_changed.connect(_on_inside_changed)
	client.furn_changed.connect(_refresh_furniture)
	_ghost = MeshInstance3D.new()
	_ghost.visible = false
	add_child(_ghost)
	_paste_ghost = MeshInstance3D.new()
	_paste_ghost.visible = false
	add_child(_paste_ghost)
	_build_plaza()


func _build_plaza() -> void:
	## میدان مرکزی (فقط مدیران حق ساخت دارند): کف سنگی + حوض.
	var lo := FWConst.PLAZA_MIN * FWConst.CELL_SIZE
	var size := float(FWConst.PLAZA_MAX - FWConst.PLAZA_MIN + 1) * FWConst.CELL_SIZE
	var hi_y := -INF
	for i in range(5):
		for j in range(5):
			hi_y = maxf(hi_y, world.height_at(lo + size * i / 4.0, lo + size * j / 4.0))
	var mb := MeshBuilder.new()
	var c := Vector3(lo + size * 0.5, hi_y, lo + size * 0.5)
	mb.add_box(c + Vector3(0, -0.9, 0), Vector3(size, 2.0, size), Color("c9c3b2"))
	mb.add_box(c + Vector3(0, 0.12, 0), Vector3(size - 0.8, 0.06, size - 0.8), Color("ddd7c6"))
	mb.add_cylinder(c + Vector3(0, 0.1, 0), 1.6, 1.5, 0.5, 10, Color("9a9a92"))
	mb.add_cylinder(c + Vector3(0, 0.5, 0), 1.3, 1.3, 0.08, 10, Color("4a97c4"))
	mb.add_cylinder(c + Vector3(0, 0.1, 0), 0.25, 0.2, 1.4, 6, Color("9a9a92"))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build()
	mi.material_override = _bmat
	add_child(mi)


func _on_snapshot() -> void:
	# snapshot بعد از سیگنال ورود می‌رسد؛ ساختمان‌های موجود را بدون انیمیشن بساز.
	for id in client.mirror.buildings:
		_spawn_building(client.mirror.buildings[id], false)


func _weather_fog() -> float:
	if client.disaster_kind() == "storm":
		return 3.0
	match client.weather:
		"rain":
			return 2.0
		"fog":
			return 4.5
	return 1.0


func _weather_light() -> float:
	if client.disaster_kind() == "storm":
		return 0.4 + _flash * 2.0
	match client.weather:
		"rain":
			return 0.55
		"fog":
			return 0.7
	return 1.0


## گرده و غبار شناور دور دوربین؛ فقط سطح ۳ و ۴، روز و بیرون از زیرزمین.
func _update_motes() -> void:
	var n: int = Q_MOTES[clampi(quality, 0, QUALITY_MAX)]
	if n <= 0:
		if _motes != null:
			_motes.emitting = false
		return
	if _motes == null:
		_motes = CPUParticles3D.new()
		_motes.lifetime = 6.0
		_motes.preprocess = 6.0
		_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_motes.emission_box_extents = Vector3(14, 3, 14)
		_motes.direction = Vector3(0.3, 0.2, 0.1)
		_motes.spread = 180.0
		_motes.gravity = Vector3(0, 0.05, 0)
		_motes.initial_velocity_min = 0.1
		_motes.initial_velocity_max = 0.35
		var qm := QuadMesh.new()
		qm.size = Vector2(0.06, 0.06)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.96, 0.8, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.material = mat
		_motes.mesh = qm
		_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_motes)
	_motes.amount = n
	_motes.emitting = client.mine_id == "" and client.weather != "rain" and _is_daytime


## باران: ذره‌های سبک که دور کانون دوربین می‌افتند (فقط وقتی هوا بارانی است).
func _update_rain() -> void:
	if _rain == null:
		_rain = CPUParticles3D.new()
		var snowy: bool = str(client.mirror.world.climate) == "winter"
		_rain.amount = (700 if quality >= 1 else 320) if snowy else (350 if quality >= 1 else 160)
		_rain.lifetime = 5.0 if snowy else 1.1
		_rain.preprocess = 1.0
		_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_rain.emission_box_extents = Vector3(24, 0.5, 24)
		_rain.direction = Vector3(0.1, -1, 0)
		_rain.spread = 14.0 if snowy else 2.0
		_rain.gravity = Vector3(0, -2.5, 0) if snowy else Vector3(0, -25, 0)
		_rain.initial_velocity_min = 1.5 if snowy else 14.0
		_rain.initial_velocity_max = 3.0 if snowy else 18.0
		var qm := QuadMesh.new()
		# در اقلیم زمستانی باران به برف تبدیل می‌شود: دانه‌های سفید درشت و آهسته
		qm.size = Vector2(0.12, 0.12) if snowy else Vector2(0.03, 0.7)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.97, 0.98, 1.0, 0.85) if snowy else Color(0.75, 0.85, 1.0, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.material = mat
		_rain.mesh = qm
		add_child(_rain)
	_rain.emitting = client.weather == "rain" or client.disaster_kind() == "storm"
	_rain.position = cam.focus + Vector3(0, 18, 0)


func _fog_base() -> float:
	return 1.6 / (float(_radius_for_quality()) * FWConst.CHUNK_SIZE)


## پنج سطح کیفیت: ۰ اقتصادی (گوشی ضعیف)، ۱ متعادل، ۲ بالا، ۳ خیلی بالا، ۴ حداکثر.
## سطح‌های ۰ تا ۲ مثل قبل‌اند؛ سایهٔ نرم گوشه‌ها (AO) روی همهٔ سطح‌ها روشن است چون تقریباً هزینه‌ای ندارد.
const QUALITY_MAX := 4
const Q_RADIUS := [2, 3, 4, 4, 5]
const Q_SCALE := [0.75, 0.9, 1.0, 1.0, 1.0]
const Q_SHADOW_DIST := [0.0, 0.0, 70.0, 90.0, 120.0]
const MOBILE_MAX_RADIUS := 4
## تفاوت سطح‌های ۲ تا ۴ روی گوشی (بدون MSAA و بدون برش‌های اضافه، پس برای رندر امن‌اند):
## تفکیک سایه (اندازهٔ اطلس)، کنتراست نور (خورشید قوی‌تر و نور محیطی ضعیف‌تر ⇒ سایه‌ها خواناتر)
## و ذرات هوا (گرده و غبار شناور). نور و اطلس هزینهٔ پردازشی تازه ندارند.
const Q_ATLAS := [1024, 1024, 1024, 2048, 2048]
const Q_SUN_MULT := [1.0, 1.0, 1.0, 1.12, 1.22]
const Q_AMBIENT_MULT := [1.0, 1.0, 1.0, 0.9, 0.8]
const Q_MOTES := [0, 0, 0, 30, 60]


## روی گوشی فاصلهٔ دید بیشتر از ۴ چانک نمی‌رود (حافظهٔ کم)؛ روی رایانه همان جدول.
func _radius_for_quality() -> int:
	var r: int = Q_RADIUS[clampi(quality, 0, QUALITY_MAX)]
	return mini(r, MOBILE_MAX_RADIUS) if OS.has_feature("mobile") else r


## MSAA و سایهٔ چندبرشی روی گوشی ضعیف (آزمایش‌شده: ۲ گیگ رم) تصویر را خراب می‌کرد؛ فقط روی رایانه روشن می‌شوند.
static func msaa_for(qi: int, mobile: bool) -> int:
	if mobile:
		return Viewport.MSAA_DISABLED
	return Viewport.MSAA_4X if qi >= 4 else (Viewport.MSAA_2X if qi == 3 else Viewport.MSAA_DISABLED)


## اندازهٔ اطلس سایه: روی گوشی حداکثر ۲۰۴۸ (حافظهٔ کم)، روی رایانه برای سطح ۳ و ۴ تا ۴۰۹۶.
static func atlas_for(qi: int, mobile: bool) -> int:
	var a: int = Q_ATLAS[clampi(qi, 0, QUALITY_MAX)]
	if not mobile and qi >= 3:
		return 4096
	return a


static func shadow_mode_for(qi: int, mobile: bool) -> int:
	if mobile or qi <= 2:
		return DirectionalLight3D.SHADOW_ORTHOGONAL
	return DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if qi >= 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


func apply_quality(q: int) -> void:
	quality = clampi(q, 0, QUALITY_MAX)
	streamer.set_radius(_radius_for_quality())
	_apply_quality_visuals()
	env.fog_density = _fog_base()


## بخش‌های بصری وابسته به سطح کیفیت: مقیاس رندر، سایه (فاصله و تعداد برش)، MSAA.
func _apply_quality_visuals() -> void:
	var qi := clampi(quality, 0, QUALITY_MAX)
	var vp := get_viewport()
	vp.scaling_3d_scale = Q_SCALE[qi]
	sun.shadow_enabled = qi >= 2
	if qi >= 2:
		sun.directional_shadow_max_distance = Q_SHADOW_DIST[qi]
		sun.directional_shadow_mode = shadow_mode_for(qi, OS.has_feature("mobile"))
		sun.shadow_blur = 1.5 if qi >= 3 else 1.0
	vp.msaa_3d = msaa_for(qi, OS.has_feature("mobile"))
	if qi >= 2:
		RenderingServer.directional_shadow_atlas_set_size(atlas_for(qi, OS.has_feature("mobile")), false)
	_update_motes()


func _setup_environment() -> void:
	sun = DirectionalLight3D.new()
	add_child(sun)
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_density = _fog_base()
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_apply_quality_visuals()


func _setup_water() -> void:
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	water.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.45, 0.68, 0.78)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.25
	m.metallic_specular = 0.8
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


# ---------------- حالت‌ها ----------------

func toggle_mode() -> void:
	if inside_id > 0 or client.mine_id != "":
		return
	set_mode("world" if mode == "life" else "life")


func set_mode(m: String) -> void:
	if m == "world" and tool != "hand":
		tool = "hand"
		tool_changed.emit()
	if m == mode:
		return
	mode = m
	cam.mode = m
	_apply_perspective()
	if m == "life":
		cam.set_life_focus(my_pos)
		joy = Vector2.ZERO
		joy_active = false
		_joy_touch = -1
	else:
		cam.focus = Vector3(my_pos.x, my_pos.y, my_pos.z)
	mode_changed.emit(m)


## دوربین را روی شخصیت مستقلِ دنبال‌شده می‌برد. اگر از محدودهٔ همگام‌سازی بیرون برود، دنبال‌کردن خاموش می‌شود
## (کلاینت فقط شخصیت‌های نزدیک را می‌شناسد؛ با «برو پیشش» می‌شود دوباره نزدیک شد).
func _follow_npc_camera() -> void:
	for n in client.npcs:
		if int(n[0]) == follow_npc_id:
			var p := Vector3(float(n[1]), world.height_at(float(n[1]), float(n[2])), float(n[2]))
			if mode == "life":
				cam.set_life_focus(p)
			else:
				cam.focus = p + Vector3(0, 1.0, 0)
			return
	follow_npc_id = -1


func focus_on_player() -> void:
	cam.focus = my_pos
	cam.focus.y = my_pos.y


# ---------------- ساختمان‌ها ----------------

func _building_transform(type: String, cx: int, cz: int) -> Vector3:
	var fp := BuildingMesh.footprint_size(type)
	var by: float = Placement.base_height(world, type, cx, cz)
	return Vector3(cx * FWConst.CELL_SIZE + fp.x * 0.5, by, cz * FWConst.CELL_SIZE + fp.y * 0.5)


func _spawn_building(b: Dictionary, animate: bool) -> void:
	var id := int(b["id"])
	if building_nodes.has(id):
		return
	var type := str(b["type"])
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BuildingMesh.get_mesh(type)
	mi.material_override = _bmat
	node.add_child(mi)
	node.position = _building_transform(type, int(b["cx"]), int(b["cz"]))
	var label_y: float = float(HEIGHTS.get(type, 3.0)) + 0.8
	if type != "road":
		var lbl := Label3D.new()
		lbl.name = "Owner"
		lbl.text = str(b["owner"])
		lbl.font = Avatar.font()
		lbl.font_size = 34
		lbl.pixel_size = 0.009
		lbl.outline_size = 9
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0, label_y, 0)
		lbl.modulate = Color("fff1c4")
		node.add_child(lbl)
	if FWConst.PRODUCERS.has(type):
		var sl := Label3D.new()
		sl.name = "Stock"
		sl.font = Avatar.font()
		sl.font_size = 34
		sl.pixel_size = 0.009
		sl.outline_size = 9
		sl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sl.position = Vector3(0, label_y + 0.7, 0)
		sl.modulate = Color("c8f08a")
		node.add_child(sl)
	add_child(node)
	building_nodes[id] = node
	_update_stock_label(id)
	if animate and _built_initial:
		node.scale = Vector3(0.05, 0.05, 0.05)
		var tw := create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if str(b["owner"]) == client.my_name:
			Sfx.play(self, "place")


func _remove_building(id: int) -> void:
	if not building_nodes.has(id):
		return
	var node: Node3D = building_nodes[id]
	building_nodes.erase(id)
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3(0.05, 0.05, 0.05), 0.25)
	tw.tween_callback(node.queue_free)


func _update_stock_label(id: int) -> void:
	if not building_nodes.has(id) or not client.mirror.buildings.has(id):
		return
	var sl: Label3D = building_nodes[id].get_node_or_null("Stock")
	if sl != null:
		sl.text = "%s: %s" % [Loc.t("stock"), Loc.digits(str(int(client.mirror.buildings[id]["stock"])))]


func _refresh_stock_labels() -> void:
	for id in building_nodes:
		_update_stock_label(id)


# ---------------- حالت ساخت ----------------

func set_build_type(t: String) -> void:
	if t != "":
		god_kind = ""
	build_type = t
	ghost_cell = Vector2i(-1, -1)
	_ghost.visible = false
	if t != "":
		_ghost.mesh = BuildingMesh.get_mesh(t)
		_auto_place_ghost()
	ghost_changed.emit("")


## بعد از انتخاب نوع ساختمان، نزدیک‌ترین جای معتبر جلوی بازیکن را خودکار پیشنهاد می‌دهد
## تا دکمهٔ تأیید بلافاصله قابل استفاده باشد. لمس زمین همچنان جای ساختمان را عوض می‌کند.
func _auto_place_ghost() -> void:
	var size: Array = FWConst.building_size(build_type)
	# جهت نگاه دوربین روی زمین (نه جهت بدن بازیکن) تا پیشنهاد همیشه جلوی چشم باشد
	var look: Vector3 = -cam.camera.global_transform.basis.z
	var fwd := Vector2(look.x, look.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector2(sin(my_yaw), cos(my_yaw))
	var base := Vector2(my_pos.x, my_pos.z) + fwd * 6.0
	var best := Vector2i(-1, -1)
	var best_d := 1.0e9
	var c0 := Vector2i(int(floor(base.x / FWConst.CELL_SIZE)), int(floor(base.y / FWConst.CELL_SIZE)))
	for dz in range(-14, 15):
		for dx in range(-14, 15):
			var cx := c0.x + dx - ((int(size[0]) - 1) >> 1)
			var cz := c0.y + dz - ((int(size[1]) - 1) >> 1)
			var d := float(dx * dx + dz * dz)
			if d < best_d and client.preview_error(build_type, cx, cz) == "":
				best_d = d
				best = Vector2i(cx, cz)
	if best.x >= 0:
		_set_ghost(best)


## جابه‌جایی پیش‌نمایش یک خانه در جهت صفحه: dir.x راست، dir.y جلو (جهت نگاه دوربین)؛ همیشه یک سلول و روی محور غالب.
func nudge_ghost(dir: Vector2) -> void:
	if build_type == "":
		return
	if ghost_cell.x < 0:
		_auto_place_ghost()
		if ghost_cell.x < 0:
			return
	var look: Vector3 = -cam.camera.global_transform.basis.z
	var right: Vector3 = cam.camera.global_transform.basis.x
	var d := Vector2(right.x, right.z) * dir.x + Vector2(look.x, look.z) * dir.y
	var step := Vector2i.ZERO
	if absf(d.x) >= absf(d.y):
		step.x = 1 if d.x > 0.0 else -1
	else:
		step.y = 1 if d.y > 0.0 else -1
	_set_ghost(ghost_cell + step)


## پیش‌نمایش را دوباره نزدیک بازیکن می‌گذارد.
func ghost_to_front() -> void:
	if build_type != "":
		_auto_place_ghost()


func _set_ghost(cell: Vector2i) -> void:
	ghost_cell = cell
	ghost_err = client.preview_error(build_type, cell.x, cell.y)
	_ghost.position = _building_transform(build_type, cell.x, cell.y)
	var m := MeshBuilder.material(0.6)
	m.albedo_color = Color(0.5, 1.0, 0.5, 0.6) if ghost_err == "" else Color(1.0, 0.35, 0.3, 0.6)
	_ghost.material_override = m
	_ghost.visible = true
	ghost_changed.emit(ghost_err)


func confirm_build() -> bool:
	if build_type == "" or ghost_cell.x < 0:
		return false
	if ghost_err != "":
		Sfx.play(self, "error")
		return false
	client.place(build_type, ghost_cell.x, ghost_cell.y)
	_ghost.visible = false
	ghost_cell = Vector2i(-1, -1)
	ghost_changed.emit("")
	return true


# ---------------- ابزارهای دست (تبر، کلنگ، بیل، چکش، قلم‌مو) ----------------

## جابه‌جایی بین دید سوم‌شخص و اول‌شخص (فقط در حالت زندگی و بیرون از ساختمان).
func set_first_person(on: bool) -> void:
	first_person = on
	_apply_perspective()
	perspective_changed.emit()


func _apply_perspective() -> void:
	var fp: bool = first_person and mode == "life" and inside_id == 0 and client.mine_id == ""
	cam.first_person = fp
	if fp:
		cam.fp_pitch = 0.0
	if my_avatar != null:
		my_avatar.visible = not fp


func set_tool(t: String) -> void:
	if not FWConst.TOOLS.has(t):
		return
	tool = t
	if t != "hand" and build_type != "":
		set_build_type("")
	tool_changed.emit()


func set_build_mode(m: String) -> void:
	if not FWConst.BUILD_MODES.has(m):
		return
	build_mode = m
	region_has_a = false
	cancel_paste_preview()
	tool_changed.emit()


func undo_build() -> void:
	client.undo_build()


## لمس‌های ابزار دسته‌ای: پر کردن/دیوار/پاک کردن/کپی (دو گوشه) و چسباندن (یک نقطه).
func _region_tap(hit: Dictionary) -> void:
	var on_block: bool = hit["kind"] == "block"
	var cell: Vector3i
	if build_mode == "clear" or build_mode == "copy":
		cell = hit["hit"] if on_block else hit["cell"]
	else:
		cell = hit["prev"] if on_block else hit["cell"]
	if not _in_reach(cell):
		Sfx.play(self, "error")
		_feedback("too_far")
		return
	if build_mode == "paste":
		if clipboard.is_empty():
			Sfx.play(self, "error")
			_feedback("clipboard_empty")
			return
		if not paste_pending or cell != paste_cell:
			paste_cell = cell
			paste_pending = true
			_show_paste_ghost()
			Sfx.play(self, "click")
			client.notice.emit("paste_preview", {})
			return
		Sfx.play(self, "place")
		client.paste_blocks(cell, clipboard)
		cancel_paste_preview()
		return
	if not region_has_a:
		region_a = cell
		region_has_a = true
		Sfx.play(self, "click")
		client.notice.emit("corner_set", {})
		tool_changed.emit()
		return
	region_has_a = false
	tool_changed.emit()
	Sfx.play(self, "place")
	match build_mode:
		"fill", "walls":
			client.build_region(build_mode, region_a, cell, block_type, paint_color)
		"clear":
			client.build_region("clear", region_a, cell, "", 0)
		"copy":
			clipboard = client.copy_region(region_a, cell)
			cancel_paste_preview()
			client.notice.emit("copied", {"n": clipboard.size() / 5})


func cancel_paste_preview() -> void:
	paste_pending = false
	if _paste_ghost != null:
		_paste_ghost.visible = false


## چرخش ۹۰ درجهٔ کلیپ‌بورد (همان لحظه پیش‌نمایش هم به‌روز می‌شود).
func rotate_clipboard() -> void:
	if clipboard.is_empty():
		return
	clipboard = Blueprints.rotate_y(clipboard)
	if paste_pending:
		_show_paste_ghost()
	tool_changed.emit()


func _show_paste_ghost() -> void:
	var ext: Vector3i = Blueprints.extent(clipboard)
	var bm := BoxMesh.new()
	bm.size = Vector3(ext) + Vector3.ONE * 0.04
	_paste_ghost.mesh = bm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.4, 0.9, 1.0, 0.35)
	_paste_ghost.material_override = m
	_paste_ghost.position = Vector3(paste_cell) + Vector3(ext) * 0.5
	_paste_ghost.visible = true


func set_block_type(t: String) -> void:
	if FWConst.BLOCK_TYPES.has(t):
		block_type = t
		tool_changed.emit()


func set_paint_color(c: int) -> void:
	paint_color = clampi(c, 0, FWConst.COLOR_COUNT - 1)
	tool_changed.emit()


## جهت نگاه دوربین (۰=+z، ۱=+x، ۲=−z، ۳=−x)؛ پله به‌سمت جلوی دوربین بالا می‌رود.
func _facing() -> int:
	var f: Vector3 = -cam.camera.global_transform.basis.z
	if absf(f.x) > absf(f.z):
		return 1 if f.x > 0.0 else 3
	return 0 if f.z > 0.0 else 2


func _in_reach(cell: Vector3i) -> bool:
	var c := Vector3(cell.x + 0.5, cell.y + 0.5, cell.z + 0.5)
	return Vector3(my_pos.x, my_pos.y + 1.0, my_pos.z).distance_to(c) <= FWConst.BLOCK_REACH


func _feedback(code: String) -> void:
	client.notice.emit(code, {})


## نزدیک‌ترین گرهٔ منبع (درخت/سنگ/خاک رس) که پرتو لمس از کنارش می‌گذرد.
const ROCKET_REACH := 14.0


## لمس موشک: ستون محور موشک (از پایین تا ۱۲ بلوک بالاتر) با پرتوی لمس سنجیده می‌شود. موقعیت موشک یا Vector2(-1e9, 0).
func _pick_rocket(o: Vector3, d: Vector3) -> Vector2:
	var best := Vector2(-1.0e9, 0.0)
	var best_t := 1.0e9
	for r in client.rockets:
		var rc := Vector2(float(r[0]) + 0.5, float(r[1]) + 0.5)
		for k in 14:
			var c := Vector3(rc.x, my_pos.y - 2.0 + float(k), rc.y)
			var t := (c - o).dot(d)
			if t > 0.0 and t < best_t and (c - (o + d * t)).length() <= 1.7:
				best_t = t
				best = rc
	return best


func _pick_resource(o: Vector3, d: Vector3, only_kind: String = "") -> Dictionary:
	var per := FWConst.RESOURCE_CELL
	var r0 := int(floor(my_pos.x / per))
	var r1 := int(floor(my_pos.z / per))
	var span := int(ceil(FWConst.GATHER_RANGE / per)) + 1
	var best := {}
	var best_d := 1.0e9
	for rz in range(r1 - span, r1 + span + 1):
		for rx in range(r0 - span, r0 + span + 1):
			if client.mirror.depleted.has("%d,%d" % [rx, rz]):
				continue
			var n: Dictionary = world.resource_in_cell(rx, rz)
			if n.is_empty():
				continue
			var kind: String = n["kind"]
			if only_kind != "" and kind != only_kind:
				continue
			var up: float = 1.4 if kind == "tree" else (0.45 if kind in ["rock", "iron_ore", "gold_ore", "chest"] else 0.15)
			var radius: float = 1.5 if kind == "tree" else 1.1
			var p := Vector3(float(n["x"]), float(n["y"]) + up * float(n["s"]), float(n["z"]))
			var t := (p - o).dot(d)
			if t < 0.0:
				continue
			var miss := (p - (o + d * t)).length()
			if miss <= radius and miss < best_d:
				best_d = miss
				best = {"rx": rx, "rz": rz, "x": float(n["x"]), "z": float(n["z"])}
	return best


func _tool_tap(pos: Vector2) -> void:
	var o: Vector3 = cam.camera.project_ray_origin(pos)
	var d: Vector3 = cam.camera.project_ray_normal(pos)
	match tool:
		"axe", "pickaxe", "shovel":
			var res := _pick_resource(o, d)
			if not res.is_empty():
				if Vector2(my_pos.x, my_pos.z).distance_to(Vector2(res["x"], res["z"])) > FWConst.GATHER_RANGE:
					Sfx.play(self, "error")
					_feedback("too_far")
					return
				Sfx.play(self, "click")
				client.gather(res["rx"], res["rz"], tool)
				return
			var hit: Dictionary = block_view.raycast(o, d)
			if tool == "pickaxe" and hit.get("kind", "") == "block":
				if not _in_reach(hit["hit"]):
					Sfx.play(self, "error")
					_feedback("too_far")
					return
				Sfx.play(self, "click")
				client.remove_block(hit["hit"])
				return
			if tool == "shovel" and hit.get("kind", "") == "ground":
				var pt: Vector3 = hit["point"]
				if Vector2(my_pos.x, my_pos.z).distance_to(Vector2(pt.x, pt.z)) > FWConst.GATHER_RANGE:
					Sfx.play(self, "error")
					_feedback("too_far")
					return
				Sfx.play(self, "click")
				client.dig(pt.x, pt.z)
				return
			Sfx.play(self, "error")
			_feedback("no_target")
		"fill":
			var fhit: Dictionary = block_view.raycast(o, d)
			if fhit.get("kind", "") != "ground":
				Sfx.play(self, "error")
				_feedback("no_target")
				return
			var fpt: Vector3 = fhit["point"]
			if Vector2(my_pos.x, my_pos.z).distance_to(Vector2(fpt.x, fpt.z)) > FWConst.GATHER_RANGE:
				Sfx.play(self, "error")
				_feedback("too_far")
				return
			Sfx.play(self, "click")
			client.fill(fpt.x, fpt.z)
		"hammer":
			var hit: Dictionary = block_view.raycast(o, d)
			if hit.is_empty():
				return
			if build_mode != "single":
				_region_tap(hit)
				return
			var cell: Vector3i = hit["prev"] if hit["kind"] == "block" else hit["cell"]
			if not _in_reach(cell):
				Sfx.play(self, "error")
				_feedback("too_far")
				return
			var err: String = client.block_preview_error(cell, block_type)
			if err != "":
				Sfx.play(self, "error")
				_feedback(err)
				return
			Sfx.play(self, "place")
			client.place_block(cell, block_type, paint_color + (16 * _facing() if block_type == "stairs" else 0))
		"brush":
			var hit: Dictionary = block_view.raycast(o, d)
			if hit.get("kind", "") != "block":
				Sfx.play(self, "error")
				_feedback("brush_blocks_only")
				return
			if not _in_reach(hit["hit"]):
				Sfx.play(self, "error")
				_feedback("too_far")
				return
			Sfx.play(self, "click")
			client.paint_block(hit["hit"], paint_color)


# ---------------- پیکینگ ----------------

func ground_hit(screen_pos: Vector2) -> Variant:
	var o: Vector3 = cam.camera.project_ray_origin(screen_pos)
	var d: Vector3 = cam.camera.project_ray_normal(screen_pos)
	var prev := 0.0
	var t := 0.0
	while t < 600.0:
		var p := o + d * t
		var h: float = world.height_at(p.x, p.z)
		if p.y <= h:
			var lo := prev
			var hi := t
			for i in range(10):
				var mid := (lo + hi) * 0.5
				var q := o + d * mid
				if q.y <= world.height_at(q.x, q.z):
					hi = mid
				else:
					lo = mid
			var r := o + d * hi
			r.y = world.height_at(r.x, r.z)
			return r
		prev = t
		t += 1.0 if t < 80.0 else 3.0
	return null


func _pick_building(screen_pos: Vector2, max_dist: float) -> int:
	var o: Vector3 = cam.camera.project_ray_origin(screen_pos)
	var d: Vector3 = cam.camera.project_ray_normal(screen_pos)
	var best := -1
	var best_t := max_dist
	for id in client.mirror.buildings:
		var b: Dictionary = client.mirror.buildings[id]
		var fp := BuildingMesh.footprint_size(b["type"])
		var base: float = Placement.base_height(world, b["type"], b["cx"], b["cz"])
		var box := AABB(Vector3(b["cx"] * FWConst.CELL_SIZE, base - 0.2, b["cz"] * FWConst.CELL_SIZE),
			Vector3(fp.x, float(HEIGHTS.get(b["type"], 3.0)) + 0.4, fp.y))
		var hit = box.intersects_ray(o, d)
		if hit != null:
			var dist := o.distance_to(hit)
			if dist < best_t:
				best_t = dist
				best = id
	return best


func _tap(pos: Vector2) -> void:
	if client.mine_id != "":
		_mine_tap(pos)
		return
	if inside_id > 0:
		return
	if mode == "life" and tool != "hand" and build_type == "":
		_tool_tap(pos)
		return
	if mode == "world" and god_kind != "" and build_type == "":
		var gh = ground_hit(pos)
		if gh != null:
			Sfx.play(self, "click")
			if god_kind == "remove":
				client.god("remove", "", gh.x, gh.z)
			elif FWConst.GOD_SHAPES.has(god_kind):
				client.god("shape", god_kind, gh.x, gh.z)
			elif god_kind == "fire":
				client.god("ignite", "fire", gh.x, gh.z)
			elif god_kind == "grove":
				client.god("grove", "grove", gh.x, gh.z)
			elif god_kind == "kingdom":
				client.civ_op("found", 0, 0, gh.x, gh.z)
			elif god_kind == "plague" or god_kind == "famine":
				client.civ_op(god_kind, 0, 0, gh.x, gh.z)
			else:
				client.god("add", god_kind, gh.x, gh.z)
		return
	if mode == "life" and tool == "hand" and build_type == "":
		var ro: Vector3 = cam.camera.project_ray_origin(pos)
		var rd: Vector3 = cam.camera.project_ray_normal(pos)
		var best_npc := -1
		var best_t := 1.0e9
		for nid in npc_avatars:
			if not npc_avatars[nid].visible:
				continue
			var c: Vector3 = npc_avatars[nid].position + Vector3(0, 1.0, 0)
			var t := (c - ro).dot(rd)
			if t > 0.0 and (c - (ro + rd * t)).length() <= 1.1 and t < best_t:
				best_t = t
				best_npc = int(nid)
		if best_npc >= 0:
			Sfx.play(self, "click")
			npc_tapped.emit(best_npc)
			return
		var rk := _pick_rocket(ro, rd)
		if rk.x > -1.0e8:
			Sfx.play(self, "click")
			if Vector2(my_pos.x, my_pos.z).distance_to(rk) > ROCKET_REACH:
				rocket_far.emit()
			else:
				rocket_tapped.emit()
			return
		var chest := _pick_resource(cam.camera.project_ray_origin(pos), cam.camera.project_ray_normal(pos), "chest")
		if not chest.is_empty():
			if Vector2(my_pos.x, my_pos.z).distance_to(Vector2(chest["x"], chest["z"])) > FWConst.GATHER_RANGE:
				Sfx.play(self, "error")
				_feedback("too_far")
				return
			Sfx.play(self, "click")
			client.gather(chest["rx"], chest["rz"], "hand")
			return
	var hit = ground_hit(pos)
	var ground_t := 1.0e9
	if hit != null:
		ground_t = cam.camera.global_position.distance_to(hit)
	if build_type != "":
		if hit == null:
			return
		var size: Array = FWConst.building_size(build_type)
		var cx := int(floor(hit.x / FWConst.CELL_SIZE)) - ((int(size[0]) - 1) >> 1)
		var cz := int(floor(hit.z / FWConst.CELL_SIZE)) - ((int(size[1]) - 1) >> 1)
		_set_ghost(Vector2i(cx, cz))
		Sfx.play(self, "click")
		return
	var id := _pick_building(pos, ground_t + 2.0)
	if id >= 0:
		Sfx.play(self, "click")
	building_tapped.emit(id)


# ---------------- ورودی ----------------

func _input(event: InputEvent) -> void:
	if not is_inside_tree() or client == null:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_on_mouse_motion(event)


func _on_touch(e: InputEventScreenTouch) -> void:
	if e.pressed:
		if is_over_ui.call(e.position):
			return
		var role := "cam"
		if mode == "life" and _joy_touch == -1 and joy_zone.has_point(e.position):
			role = "joy"
			_joy_touch = e.index
			joy_origin = e.position
			joy_active = true
		_touches[e.index] = {"start": e.position, "pos": e.position, "t0": Time.get_ticks_msec(), "role": role, "moved": 0.0, "fired": false}
		_pinch_dist = 0.0
	elif _touches.has(e.index):
		var t: Dictionary = _touches[e.index]
		if t["role"] == "joy":
			_joy_touch = -1
			joy = Vector2.ZERO
			joy_active = false
		elif _touches.size() == 1 and not bool(t.get("fired", false)) and float(t["moved"]) < 24.0 and Time.get_ticks_msec() - int(t["t0"]) < 400:
			_tap(e.position)
		_touches.erase(e.index)
		_pinch_dist = 0.0


func _on_drag(e: InputEventScreenDrag) -> void:
	if not _touches.has(e.index):
		return
	var t: Dictionary = _touches[e.index]
	t["pos"] = e.position
	t["moved"] = float(t["moved"]) + e.relative.length()
	if t["role"] == "joy":
		joy = ((e.position - joy_origin) / 80.0).limit_length(1.0)
		return
	var cams: Array = []
	for k in _touches:
		if _touches[k]["role"] == "cam":
			cams.append(_touches[k])
	if cams.size() >= 2:
		var d: float = cams[0]["pos"].distance_to(cams[1]["pos"])
		if _pinch_dist > 0.0 and d > 1.0:
			cam.zoom_by(_pinch_dist / d)
		_pinch_dist = d
	elif mode == "life":
		cam.rotate_by(e.relative.x * 0.006, e.relative.y * 0.004)
	else:
		var k: float = cam.world_distance * 0.0014
		cam.pan(-e.relative.x * k, e.relative.y * k)


func _on_mouse_button(e: InputEventMouseButton) -> void:
	if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
		if not is_over_ui.call(e.position):
			cam.zoom_by(0.9)
	elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
		if not is_over_ui.call(e.position):
			cam.zoom_by(1.1)
	elif e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if is_over_ui.call(e.position):
				return
			_mouse_left = {"t0": Time.get_ticks_msec(), "moved": 0.0, "pos": e.position, "fired": false}
		elif not _mouse_left.is_empty():
			if not bool(_mouse_left.get("fired", false)) and float(_mouse_left["moved"]) < 8.0 and Time.get_ticks_msec() - int(_mouse_left["t0"]) < 500:
				_tap(e.position)
			_mouse_left = {}


func _on_mouse_motion(e: InputEventMouseMotion) -> void:
	var left := not _mouse_left.is_empty()
	var right := (e.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
	if left:
		_mouse_left["moved"] = float(_mouse_left["moved"]) + e.relative.length()
	if right or (left and mode == "life" and float(_mouse_left.get("moved", 0.0)) > 8.0):
		cam.rotate_by(e.relative.x * 0.005, e.relative.y * 0.004)
	elif left and mode == "world" and float(_mouse_left["moved"]) > 8.0:
		var k: float = cam.world_distance * 0.0016
		cam.pan(-e.relative.x * k, e.relative.y * k)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M or event.keycode == KEY_TAB:
			toggle_mode()


# ---------------- به‌روزرسانی هر فریم ----------------

func _keyboard_vector() -> Vector2:
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit:
		return Vector2.ZERO
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v


func _check_long_press() -> void:
	var now := Time.get_ticks_msec()
	if _touches.size() == 1:
		for k in _touches:
			var t: Dictionary = _touches[k]
			if t["role"] == "cam" and not bool(t.get("fired", false)) and float(t["moved"]) < 24.0 and now - int(t["t0"]) >= LONG_PRESS_MS:
				t["fired"] = true
				_long_press(t["pos"])
	if not _mouse_left.is_empty() and not bool(_mouse_left.get("fired", false)) and float(_mouse_left["moved"]) < 8.0 and now - int(_mouse_left["t0"]) >= LONG_PRESS_MS:
		_mouse_left["fired"] = true
		_long_press(_mouse_left["pos"])


## نگه داشتن روی یک بلوک (با چکش، کلنگ یا قلم‌مو) آن را برمی‌دارد و موادش برمی‌گردد.
func _long_press(pos: Vector2) -> void:
	if inside_id > 0 or client.mine_id != "":
		return
	# نگه داشتن روی هر ساختمان (حتی وقتی منوی ساخت باز است) اطلاعاتش را با دکمهٔ «تخریب» باز می‌کند.
	var bhit = ground_hit(pos)
	var bt := 1.0e9
	if bhit != null:
		bt = cam.camera.global_position.distance_to(bhit)
	var bid := _pick_building(pos, bt + 2.0)
	if bid >= 0:
		Input.vibrate_handheld(35)
		Sfx.play(self, "click")
		building_tapped.emit(bid)
		return
	var ro: Vector3 = cam.camera.project_ray_origin(pos)
	var rd: Vector3 = cam.camera.project_ray_normal(pos)
	# بلوک (با ابزار دست/چکش/کلنگ/قلم‌مو، فقط در حالت زندگی)
	if mode == "life" and (tool == "hammer" or tool == "pickaxe" or tool == "brush" or tool == "hand"):
		var hit: Dictionary = block_view.raycast(ro, rd)
		if hit.get("kind", "") == "block":
			if not _in_reach(hit["hit"]):
				Sfx.play(self, "error")
				_feedback("too_far")
				return
			Input.vibrate_handheld(35)
			Sfx.play(self, "click")
			client.remove_block(hit["hit"])
			return
	# درخت/سنگ/حیوان گذاشته‌شده توسط مدیر یا روستا (مدیر؛ در هر دو حالت دید)
	var god_id := -1
	var god_t := 1.0e9
	for gid in god_nodes:
		var c: Vector3 = god_nodes[gid].position + Vector3(0, 0.9, 0)
		var t := (c - ro).dot(rd)
		if t > 0.0 and (c - (ro + rd * t)).length() <= 1.4 and t < god_t:
			god_t = t
			god_id = int(gid)
	if god_id >= 0:
		if not FWConst.is_admin(client.role):
			Sfx.play(self, "error")
			_feedback("forbidden")
			return
		var gp: Vector3 = god_nodes[god_id].position
		Input.vibrate_handheld(35)
		Sfx.play(self, "click")
		client.god("remove", "", gp.x, gp.z)
		return
	# منبع طبیعی (درخت، سنگ، سنگ معدن، صندوق): حذف دائمی توسط مدیر، باید نزدیک باشید
	if mode == "life":
		var res := _pick_resource(ro, rd)
		if not res.is_empty():
			if not FWConst.is_admin(client.role):
				Sfx.play(self, "error")
				_feedback("forbidden")
				return
			if Vector2(my_pos.x, my_pos.z).distance_to(Vector2(res["x"], res["z"])) > FWConst.GATHER_RANGE:
				Sfx.play(self, "error")
				_feedback("too_far")
				return
			Input.vibrate_handheld(35)
			Sfx.play(self, "click")
			client.gather(res["rx"], res["rz"], "remove")


## نشانگر حلقه‌ای و ستون نور برای هر میدان ساخته‌شدهٔ بازیکنان (پروتکل ۳۱).
var _arena_marks: Node3D = null
var _prop_nodes: Array = []          # اشیای سفارشی میدان (جایزهٔ زمان / تله)
var _prop_mesh_bonus: ArrayMesh
var _prop_mesh_hazard: ArrayMesh


## اشیای سفارشی: وسط دور فقط اشیای باقی‌ماندهٔ همان دور، در غیر این‌صورت اشیای همهٔ میدان‌ها.
func _sync_props() -> void:
	for n in _prop_nodes:
		n.queue_free()
	_prop_nodes.clear()
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	if _prop_mesh_bonus == null:
		var b := MeshBuilder.new()
		b.add_box(Vector3(0, 0.9, 0), Vector3(0.8, 0.8, 0.8), Color("4ac8ff"))
		b.add_box(Vector3(0, 1.6, 0), Vector3(0.3, 0.5, 0.3), Color("d6f4ff"))
		_prop_mesh_bonus = b.build()
		var hz := MeshBuilder.new()
		hz.add_box(Vector3(0, 0.25, 0), Vector3(1.8, 0.5, 1.8), Color("8c1f1f"))
		hz.add_box(Vector3(0, 0.8, 0), Vector3(0.5, 0.8, 0.5), Color("ff4a3a"))
		_prop_mesh_hazard = hz.build()
	var all: Array = []
	if bool(client.minigame.get("active", false)):
		all = client.minigame.get("props", [])
	else:
		for a in client.arenas:
			all.append_array(a.get("props", []))
	for p in all:
		var node := MeshInstance3D.new()
		node.mesh = _prop_mesh_bonus if str(p[0]) == "bonus" else _prop_mesh_hazard
		node.material_override = _god_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(float(p[1]), world.height_at(float(p[1]), float(p[2])), float(p[2]))
		add_child(node)
		_prop_nodes.append(node)


## مرز کشورها (پروتکل ۴۵): یک حلقهٔ رنگی دور هر سکونتگاه و ستون بلند روی پایتخت.
var _civ_marks: Node3D = null


func _sync_civ() -> void:
	if _civ_marks != null:
		_civ_marks.queue_free()
	_civ_marks = Node3D.new()
	add_child(_civ_marks)
	var terr_by_id: Dictionary = {}
	for t in client.civ.get("terr", []):
		terr_by_id[int(t[0])] = t
	for k in client.civ.get("k", []):
		var col: Color = FWConst.CIV_COLORS[int(k[2]) % FWConst.CIV_COLORS.size()]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(col.r, col.g, col.b, 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var capital := true
		var flat: Array = (terr_by_id.get(int(k[0]), []) as Array)
		var cells: Array = flat[2] if flat.size() >= 3 else []
		if cells.size() >= 2:
			# مرز سلولی: یک خانهٔ تخت روی هر سلول مرزی (یک MultiMesh برای هر کشور)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var bm := BoxMesh.new()
			bm.size = Vector3(Civ.CELL * 0.94, 0.3, Civ.CELL * 0.94)
			mm.mesh = bm
			mm.instance_count = int(cells.size() / 2)
			for i in range(mm.instance_count):
				var ctr: Vector2 = Civ.cell_center(Vector2i(int(cells[i * 2]), int(cells[i * 2 + 1])))
				mm.set_instance_transform(i, Transform3D(Basis(), Vector3(ctr.x, client.mirror.ground_height(ctr.x, ctr.y) + 0.3, ctr.y)))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = mat
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_civ_marks.add_child(mmi)
		for s in k[7]:
			var x: float = float(s[0])
			var z: float = float(s[1])
			var gy: float = client.mirror.ground_height(x, z)
			if cells.size() < 2:   # دلیل: سرور قدیمی مرز سلولی نمی‌فرستد؛ حلقهٔ دایره‌ای قبلی
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = Civ.SETTLE_RADIUS - 0.4
				tm.outer_radius = Civ.SETTLE_RADIUS
				tm.rings = 32
				tm.ring_segments = 4
				ring.mesh = tm
				ring.material_override = mat
				ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ring.position = Vector3(x, gy + 0.3, z)
				_civ_marks.add_child(ring)
			var h: float = 16.0 if capital else 6.0
			var pillar := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.3
			cm.bottom_radius = 0.3
			cm.height = h
			pillar.mesh = cm
			pillar.material_override = mat
			pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pillar.position = Vector3(x, gy + h * 0.5, z)
			_civ_marks.add_child(pillar)
			capital = false


func _sync_arenas() -> void:
	if _arena_marks != null:
		_arena_marks.queue_free()
	_arena_marks = Node3D.new()
	add_child(_arena_marks)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.82, 0.25, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for a in client.arenas:
		var x: float = float(a["x"])
		var z: float = float(a["z"])
		var r: float = float(a["r"])
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = maxf(0.1, r - 0.35)
		tm.outer_radius = r
		tm.rings = 32
		tm.ring_segments = 4
		ring.mesh = tm
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = Vector3(x, client.mirror.ground_height(x, z) + 0.25, z)
		_arena_marks.add_child(ring)
		var pillar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.2
		cm.height = 10.0
		pillar.mesh = cm
		pillar.material_override = mat
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pillar.position = Vector3(x, client.mirror.ground_height(x, z) + 5.0, z)
		_arena_marks.add_child(pillar)


func _process(delta: float) -> void:
	if client == null or not client.is_logged_in:
		return
	_check_long_press()
	_update_obstacles()
	_update_ball()
	var dt := minf(delta, 0.1)
	_update_foes(dt)
	_update_wild(dt)
	var kb := _keyboard_vector()
	if not (get_viewport().gui_get_focus_owner() is LineEdit):
		if Input.is_key_pressed(KEY_Q):
			cam.yaw += dt * 1.8
		if Input.is_key_pressed(KEY_E):
			cam.yaw -= dt * 1.8
	_update_fly(dt)
	_update_hop(dt)
	if follow_npc_id >= 0 and (joy + kb).length() > 0.05:
		follow_npc_id = -1   # بازیکن خودش حرکت کرد
	if mode == "life":
		_move_player(dt, joy + kb)
		cam.set_life_focus(my_pos + Vector3(0.0, my_alt, 0.0))
	else:
		if kb.length() > 0.0:
			var speed: float = cam.world_distance * 0.9 * dt
			cam.pan(kb.x * speed, -kb.y * speed)
	if follow_npc_id >= 0:
		_follow_npc_camera()
	var underground: bool = client.mine_id != ""
	if inside_id == 0 and not underground:
		streamer.update_focus(cam.focus)
	if underground:
		mine_view.follow(my_pos)
	# دوربین نمای شهر دور است؛ مه را کم می‌کنیم تا رنگ‌ها شسته نشوند.
	env.fog_density = lerpf(env.fog_density, _fog_base() * _weather_fog() * (1.0 if mode == "life" else 0.22), minf(dt * 3.0, 1.0))
	if not underground:
		_update_rain()
	if _motes != null:
		_motes.position = cam.focus + Vector3(0, 2.5, 0)
		_motes.emitting = not underground and client.weather != "rain" and _is_daytime and quality >= 3
	water.position = Vector3(snappedf(cam.focus.x, 16.0), 0.0, snappedf(cam.focus.z, 16.0))
	_time = lerpf(_time + dt * FWConst.TIME_SCALE * client.time_speed, client.world_time, minf(dt * 0.5, 1.0))
	if not underground:
		_update_sky(fposmod(_time, 86400.0) / 3600.0)
	_sync_remote(dt)
	_sync_trains()
	_label_acc += dt
	if _label_acc > 0.25:
		_label_acc = 0.0
		_update_label_visibility()


func can_fly() -> bool:
	return client.creative and inside_id == 0 and client.mine_id == "" and mode == "life" and not client.boating and not client.mounted and not client.driving and not client.riding


## دکمهٔ پرواز: اولین بار بلند می‌شود؛ بار بعد فرود می‌آید (فقط روی نقطهٔ قابل‌راه‌رفتن).
func toggle_flight() -> void:
	if not flying:
		if not can_fly():
			return
		flying = true
		_landing = false
		my_alt = maxf(my_alt, 1.5)
		fly_changed.emit(true)
	else:
		_landing = not _landing


func _update_fly(dt: float) -> void:
	if flying and not can_fly():
		flying = false
		_landing = false
		my_alt = 0.0
		fly_changed.emit(false)
		my_avatar.teleport_to(my_pos)
		return
	if not flying:
		return
	var v: float = fly_vert
	if not (get_viewport().gui_get_focus_owner() is LineEdit):
		if Input.is_key_pressed(KEY_SPACE):
			v += 1.0
		if Input.is_key_pressed(KEY_SHIFT):
			v -= 1.0
	if _landing:
		v = -1.0
	my_alt = clampf(my_alt + clampf(v, -1.0, 1.0) * FWConst.FLY_CLIMB_SPEED * dt, 0.0, FWConst.FLY_MAX_ALT)
	if my_alt <= FWConst.FLY_MIN_ALT + 0.05 and v < 0.0:
		if client.mirror.is_walkable(my_pos.x, my_pos.z, my_pos.y):
			my_alt = 0.0
			flying = false
			_landing = false
			fly_changed.emit(false)
		else:
			my_alt = 0.6  # بالای ساختمان یا آب فرود ممکن نیست؛ بالاتر بمان
	my_pos.y = client.mirror.ground_height(my_pos.x, my_pos.z, my_pos.y)
	my_avatar.position = my_pos + Vector3(0.0, my_alt, 0.0)
	my_avatar.target = my_avatar.position
	_alt_acc += dt
	if _alt_acc >= 0.1 and absf(my_alt - _alt_sent) > 0.05:
		_alt_acc = 0.0
		_alt_sent = my_alt
		client.send_move(my_pos.x, my_pos.z, my_yaw, my_alt)


func can_hop() -> bool:
	return not client.creative and inside_id == 0 and client.mine_id == "" and mode == "life" and not client.boating and not client.mounted and not client.driving and not client.riding and not flying


## پرش: سرعت اولیهٔ ثابت؛ ارتفاع و مدت هوا را جاذبهٔ اقلیم تعیین می‌کند. در ماه حدود ۶ برابر بلندتر است.
func try_hop() -> void:
	if hopping or not can_hop():
		return
	hopping = true
	_hop_vy = Gravity.JUMP_SPEED
	_hop_acc = 0.0


func _update_hop(dt: float) -> void:
	if not hopping:
		if mode == "life" and can_hop() and Input.is_key_pressed(KEY_SPACE) and not (get_viewport().gui_get_focus_owner() is LineEdit):
			try_hop()
		if not hopping:
			return
	if not can_hop():
		hopping = false
		_hop_vy = 0.0
		my_alt = 0.0
		my_avatar.teleport_to(my_pos)
		return
	_hop_vy -= Gravity.g(str(client.mirror.world.climate)) * dt
	my_alt += _hop_vy * dt
	var landed: bool = my_alt <= 0.0
	if landed:
		my_alt = 0.0
		hopping = false
		_hop_vy = 0.0
	my_avatar.position = my_pos + Vector3(0.0, my_alt, 0.0)
	my_avatar.target = my_avatar.position
	_hop_acc += dt
	if landed or _hop_acc >= 0.1:
		_hop_acc = 0.0
		_alt_sent = my_alt
		client.send_move(my_pos.x, my_pos.z, my_yaw, my_alt)


func _move_player(dt: float, input: Vector2) -> void:
	if client.riding:
		return   # روی قطار جای بازیکن را قطار تعیین می‌کند (_ride_follow)
	var len := minf(input.length(), 1.0)
	if len < 0.08:
		return
	if inside_id > 0:
		var d: Vector3 = (cam.right_flat() * input.x + cam.forward_flat() * (-input.y)).normalized()
		var rel: Vector3 = InteriorMesh.clamp_to_room(my_pos - _interior_origin + d * FWConst.PLAYER_SPEED * 0.6 * len * dt)
		my_pos = _interior_origin + rel
		my_yaw = atan2(d.x, d.z)
		my_avatar.position = my_pos
		my_avatar.target = my_pos
		my_avatar.target_yaw = my_yaw
		return
	if client.mine_id != "" and mine_view.in_mine():
		_move_in_mine(dt, len, (cam.right_flat() * input.x + cam.forward_flat() * (-input.y)).normalized())
		return
	var dir: Vector3 = (cam.right_flat() * input.x + cam.forward_flat() * (-input.y)).normalized()
	var speed_mult: float = FWConst.RACE_SPEED_MULT if (client.race_active() or bool(client.minigame.get("rc", false))) else 1.0
	if client.boating:
		speed_mult = FWConst.BOAT_SPEED_MULT
	elif client.driving:
		speed_mult = FWConst.CAR_SPEED_MULT
		speed_mult *= client.mirror.car_surface_mult(my_pos.x, my_pos.z)
	elif client.mounted:
		speed_mult = FWConst.HORSE_SPEED_MULT
	var step := dir * FWConst.PLAYER_SPEED * speed_mult * (FWConst.FLY_SPEED_MULT if (flying and my_alt > FWConst.FLY_MIN_ALT) else 1.0) * len * dt
	var nx := my_pos.x + step.x
	var nz := my_pos.z + step.z
	var lo := -FWConst.WORLD_LIMIT
	var hi := FWConst.CITY_SIZE + FWConst.WORLD_LIMIT
	var mirror = client.mirror
	var airborne: bool = flying and my_alt > FWConst.FLY_MIN_ALT
	if client.boating:
		# قایق فقط روی آب می‌رود؛ لمس ساحل (بیرون از مسابقه) پیاده می‌کند (سرور تصمیم نهایی را می‌گیرد).
		var can_beach: bool = not client.race_active()
		var on_x: bool = Boat.is_water(mirror, nx, my_pos.z) or (can_beach and mirror.is_walkable(nx, my_pos.z, my_pos.y))
		var on_z: bool = Boat.is_water(mirror, my_pos.x, nz) or (can_beach and mirror.is_walkable(my_pos.x, nz, my_pos.y))
		if (Boat.is_water(mirror, nx, nz) or (can_beach and mirror.is_walkable(nx, nz, my_pos.y))) and nx > lo and nx < hi and nz > lo and nz < hi:
			my_pos.x = nx
			my_pos.z = nz
		elif on_x:
			my_pos.x = nx
		elif on_z:
			my_pos.z = nz
		else:
			return
		my_pos.y = FWConst.SEA_LEVEL if Boat.is_water(mirror, my_pos.x, my_pos.z) else mirror.ground_height(my_pos.x, my_pos.z, my_pos.y)
	elif airborne:
		# در هوا فقط مرز جهان مانع است؛ ساختمان و آب را می‌شود رد کرد.
		my_pos.x = clampf(nx, lo + 0.01, hi - 0.01)
		my_pos.z = clampf(nz, lo + 0.01, hi - 0.01)
	elif mirror.is_walkable(nx, nz, my_pos.y) and nx > lo and nx < hi and nz > lo and nz < hi:
		my_pos.x = nx
		my_pos.z = nz
	elif mirror.is_walkable(nx, my_pos.z, my_pos.y):
		my_pos.x = nx
	elif mirror.is_walkable(my_pos.x, nz, my_pos.y):
		my_pos.z = nz
	else:
		return
	if not client.boating:
		my_pos.y = client.mirror.ground_height(my_pos.x, my_pos.z, my_pos.y)
	my_yaw = atan2(dir.x, dir.z)
	my_avatar.position = my_pos + Vector3(0.0, my_alt, 0.0)
	my_avatar.target = my_avatar.position
	my_avatar.target_yaw = my_yaw
	_send_acc += dt
	if _send_acc >= 0.05:
		_send_acc = 0.0
		var cur := Vector2(my_pos.x, my_pos.z)
		if cur.distance_to(_last_sent) > 0.01:
			_last_sent = cur
			_alt_sent = my_alt
			client.send_move(my_pos.x, my_pos.z, my_yaw, my_alt)


func _on_inside_changed(id: int) -> void:
	if id > 0 and client.mirror.buildings.has(id):
		_enter_interior(id)
	else:
		_exit_interior()


func _enter_interior(id: int) -> void:
	var type: String = str(client.mirror.buildings[id]["type"])
	_outside_pos = my_pos
	inside_id = id
	_apply_perspective()
	build_type = ""
	_ghost.visible = false
	if _interior != null:
		_interior.queue_free()
	_interior = Node3D.new()
	_interior.position = _interior_origin
	add_child(_interior)
	var mi := MeshInstance3D.new()
	mi.mesh = InteriorMesh.get_mesh(type)
	mi.material_override = _bmat
	_interior.add_child(mi)
	_furn_mesh = MeshInstance3D.new()
	_furn_mesh.material_override = _bmat
	_interior.add_child(_furn_mesh)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.0, 0.5)
	lamp.omni_range = 16.0
	lamp.light_energy = 1.1
	_interior.add_child(lamp)
	set_mode("life")
	joy = Vector2.ZERO
	my_pos = _interior_origin + InteriorMesh.entry_point()
	my_avatar.teleport_to(my_pos)
	cam.life_distance = 6.5
	cam.set_life_focus(my_pos)
	cam.snap(cam.focus)


## مش مبلمان را از فهرست فعلی کلاینت دوباره می‌سازد.
func _refresh_furniture() -> void:
	if _furn_mesh != null and is_instance_valid(_furn_mesh):
		_furn_mesh.mesh = InteriorMesh.furniture_mesh(client.furn)


## موقعیت بازیکن نسبت به مرکز اتاق (x, z) هنگام بودن داخل ساختمان.
func room_pos() -> Vector2:
	return Vector2(my_pos.x - _interior_origin.x, my_pos.z - _interior_origin.z)


func _exit_interior() -> void:
	if inside_id == 0:
		return
	_furn_mesh = null
	inside_id = 0
	_apply_perspective()
	if _interior != null:
		_interior.queue_free()
		_interior = null
	cam.life_distance = 9.0
	my_pos = _outside_pos
	my_avatar.teleport_to(my_pos)
	cam.set_life_focus(my_pos)
	cam.snap(cam.focus)
	streamer.update_focus(my_pos)
	_last_sent = Vector2(-9999, -9999)


## نزدیک‌ترین ورودی معدن در برد ورود (برای دکمهٔ «ورود به معدن»)؛ "" اگر نبود.
func near_mine_id() -> String:
	if client == null or client.mine_id != "" or inside_id > 0 or mode != "life":
		return ""
	var e: Dictionary = mine_view.nearest_entrance(my_pos.x, my_pos.z, FWConst.MINE_ENTER_RANGE)
	return str(e.get("id", ""))


func _on_mine_changed(id: String) -> void:
	if id != "":
		_enter_mine(id)
	else:
		_exit_mine()


func _enter_mine(id: String) -> void:
	_outside_pos = my_pos
	build_type = ""
	_ghost.visible = false
	set_mode("life")
	joy = Vector2.ZERO
	mine_view.enter(id, client.mine_depleted)
	village_view.visible = false
	_set_underground(true, id.begins_with("h"))
	var sp: Vector2 = Mine.spawn_point(mine_view.layout())
	my_pos = mine_view.to_world(sp.x, sp.y)
	my_yaw = PI
	_apply_perspective()
	my_avatar.teleport_to(my_pos)
	my_avatar.target_yaw = my_yaw
	cam.life_distance = 8.5
	cam.life_pitch_min = -34.0
	cam.life_pitch_offset = -30.0
	cam.yaw = 0.0
	cam.set_life_focus(my_pos)
	cam.snap(cam.focus)
	_last_sent = Vector2(-9999, -9999)


func _exit_mine() -> void:
	if not mine_view.in_mine():
		return
	var e: Dictionary = world.mine_entrance(mine_view.mine_id())
	mine_view.leave()
	village_view.visible = true
	_set_underground(false)
	if e.is_empty():
		my_pos = _outside_pos
	else:
		my_pos = Vector3(float(e["ex"]), client.mirror.ground_height(float(e["ex"]), float(e["ez"])), float(e["ez"]))
		my_yaw = float(e["yaw"])
	_apply_perspective()
	my_avatar.teleport_to(my_pos)
	cam.life_distance = 9.0
	cam.life_pitch_min = -20.0
	cam.life_pitch_offset = 0.0
	cam.yaw = my_yaw + PI
	cam.set_life_focus(my_pos)
	cam.snap(cam.focus)
	streamer.update_focus(my_pos)
	mine_view.set_surface_visible(true)
	_last_sent = Vector2(-9999, -9999)


## زیرزمین: آسمان و خورشید و مه خاموش، فقط چراغ شخصیت و نور محیطی ضعیف.
func _set_underground(on: bool, bright: bool = false) -> void:
	if on and bright:
		# داخل خانهٔ روستا: روشن و گرم (نه غار تاریک).
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.5, 0.62, 0.74)
		env.ambient_light_color = Color(0.95, 0.9, 0.82)
		env.ambient_light_energy = 1.1
		env.fog_enabled = false
		sun.light_energy = 0.6
		sun.shadow_enabled = false
		water.visible = false
		if _rain != null:
			_rain.emitting = false
	elif on:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.012, 0.012, 0.018)
		env.ambient_light_color = Color(0.34, 0.33, 0.4)
		env.ambient_light_energy = 1.0
		env.fog_enabled = false
		sun.light_energy = 0.0
		sun.shadow_enabled = false
		water.visible = false
		if _rain != null:
			_rain.emitting = false
	else:
		env.background_mode = Environment.BG_SKY
		env.fog_enabled = true
		sun.shadow_enabled = quality >= 2
		water.visible = true


func _move_in_mine(dt: float, len: float, d: Vector3) -> void:
	var lay: Dictionary = mine_view.layout()
	var cur: Vector2 = mine_view.to_mine(my_pos)
	var nxt: Vector2 = cur + Vector2(d.x, d.z) * FWConst.PLAYER_SPEED * len * dt
	if Mine.walkable(lay, nxt.x, nxt.y):
		cur = nxt
	elif Mine.walkable(lay, nxt.x, cur.y):
		cur.x = nxt.x
	elif Mine.walkable(lay, cur.x, nxt.y):
		cur.y = nxt.y
	else:
		return
	my_pos = mine_view.to_world(cur.x, cur.y)
	my_yaw = atan2(d.x, d.z)
	my_avatar.position = my_pos
	my_avatar.target = my_pos
	my_avatar.target_yaw = my_yaw
	_send_acc += dt
	if _send_acc >= 0.05:
		_send_acc = 0.0
		if cur.distance_to(_last_sent) > 0.01:
			_last_sent = cur
			client.send_move(cur.x, cur.y, my_yaw)


## لمس در معدن: سنگ معدن را برمی‌دارد (ابزار را سرور از نوع سنگ می‌فهمد).
func _mine_tap(pos: Vector2) -> void:
	var idx: int = mine_view.pick_node(cam.camera.project_ray_origin(pos), cam.camera.project_ray_normal(pos))
	if idx < 0:
		return
	var n: Dictionary = Mine.node_of(mine_view.layout(), idx)
	if mine_view.to_mine(my_pos).distance_to(Vector2(float(n["x"]), float(n["z"]))) > FWConst.MINE_GATHER_RANGE:
		Sfx.play(self, "error")
		_feedback("too_far")
		return
	Sfx.play(self, "click")
	client.mine_gather(idx)


func _on_teleported(p: Vector2) -> void:
	if client.mine_id != "" and mine_view.in_mine():
		my_pos = mine_view.to_world(p.x, p.y)
		my_avatar.teleport_to(my_pos)
		_last_sent = p
		return
	if inside_id > 0:
		return
	my_pos = Vector3(p.x, FWConst.SEA_LEVEL if client.boating else client.mirror.ground_height(p.x, p.y), p.y)
	my_avatar.teleport_to(my_pos)
	_last_sent = p


func set_god_kind(k: String) -> void:
	god_kind = k
	if k != "":
		set_build_type("")


func _god_mesh(kind: String) -> ArrayMesh:
	if _god_meshes.has(kind):
		return _god_meshes[kind]
	var mb := MeshBuilder.new()
	match kind:
		"sheep":
			mb.add_box(Vector3(0, 0.55, 0), Vector3(0.7, 0.55, 1.0), Color("f2f0e8"))
			mb.add_box(Vector3(0, 0.75, 0.6), Vector3(0.35, 0.35, 0.35), Color("3a3a3a"))
			for lx in [-0.22, 0.22]:
				for lz in [-0.35, 0.35]:
					mb.add_box(Vector3(lx, 0.15, lz), Vector3(0.12, 0.3, 0.12), Color("3a3a3a"))
		"deer":
			mb.add_box(Vector3(0, 1.0, 0), Vector3(0.55, 0.6, 1.3), Color("a8703c"))
			mb.add_box(Vector3(0, 1.55, 0.75), Vector3(0.28, 0.6, 0.28), Color("a8703c"))
			mb.add_box(Vector3(0, 1.95, 0.8), Vector3(0.3, 0.3, 0.4), Color("8f5a2c"))
			for lx in [-0.18, 0.18]:
				for lz in [-0.5, 0.5]:
					mb.add_box(Vector3(lx, 0.35, lz), Vector3(0.1, 0.7, 0.1), Color("6b4a2d"))
		"rabbit":
			mb.add_box(Vector3(0, 0.22, 0), Vector3(0.3, 0.3, 0.45), Color("d9cfc0"))
			mb.add_box(Vector3(0, 0.4, 0.25), Vector3(0.22, 0.22, 0.22), Color("d9cfc0"))
			mb.add_box(Vector3(-0.06, 0.65, 0.25), Vector3(0.06, 0.28, 0.06), Color("d9cfc0"))
			mb.add_box(Vector3(0.06, 0.65, 0.25), Vector3(0.06, 0.28, 0.06), Color("d9cfc0"))
		"fox":
			mb.add_box(Vector3(0, 0.45, 0), Vector3(0.38, 0.4, 0.85), Color("d9702a"))
			mb.add_box(Vector3(0, 0.6, 0.5), Vector3(0.3, 0.3, 0.32), Color("d9702a"))
			mb.add_box(Vector3(0, 0.55, 0.72), Vector3(0.14, 0.14, 0.14), Color("f2e8d8"))
			mb.add_box(Vector3(-0.1, 0.82, 0.48), Vector3(0.08, 0.14, 0.08), Color("3a2a1a"))
			mb.add_box(Vector3(0.1, 0.82, 0.48), Vector3(0.08, 0.14, 0.08), Color("3a2a1a"))
			mb.add_box(Vector3(0, 0.5, -0.65), Vector3(0.16, 0.16, 0.5), Color("f2e8d8"))
			for lx in [-0.12, 0.12]:
				for lz in [-0.28, 0.28]:
					mb.add_box(Vector3(lx, 0.12, lz), Vector3(0.08, 0.24, 0.08), Color("3a2a1a"))
		"horned_sheep":
			mb.add_box(Vector3(0, 0.6, 0), Vector3(0.65, 0.6, 1.1), Color("e8dcc4"))
			mb.add_box(Vector3(0, 0.95, 0.65), Vector3(0.32, 0.4, 0.32), Color("7a5a3a"))
			mb.add_box(Vector3(-0.14, 1.28, 0.65), Vector3(0.06, 0.3, 0.06), Color("4a3524"))
			mb.add_box(Vector3(0.14, 1.28, 0.65), Vector3(0.06, 0.3, 0.06), Color("4a3524"))
			for lx in [-0.2, 0.2]:
				for lz in [-0.4, 0.4]:
					mb.add_box(Vector3(lx, 0.17, lz), Vector3(0.11, 0.34, 0.11), Color("4a3524"))
		"jackalope":
			mb.add_box(Vector3(0, 0.25, 0), Vector3(0.32, 0.32, 0.5), Color("b08a5c"))
			mb.add_box(Vector3(0, 0.45, 0.28), Vector3(0.24, 0.24, 0.24), Color("b08a5c"))
			mb.add_box(Vector3(-0.07, 0.72, 0.28), Vector3(0.06, 0.3, 0.06), Color("b08a5c"))
			mb.add_box(Vector3(0.07, 0.72, 0.28), Vector3(0.06, 0.3, 0.06), Color("b08a5c"))
			mb.add_box(Vector3(-0.05, 0.85, 0.3), Vector3(0.04, 0.4, 0.04), Color("5a3d22"))
			mb.add_box(Vector3(0.05, 0.85, 0.3), Vector3(0.04, 0.4, 0.04), Color("5a3d22"))
		"wool_rabbit":
			mb.add_box(Vector3(0, 0.3, 0), Vector3(0.42, 0.4, 0.55), Color("f6f2ea"))
			mb.add_box(Vector3(0, 0.5, 0.3), Vector3(0.24, 0.24, 0.24), Color("f6f2ea"))
			mb.add_box(Vector3(-0.06, 0.78, 0.3), Vector3(0.06, 0.3, 0.06), Color("e0d6c6"))
			mb.add_box(Vector3(0.06, 0.78, 0.3), Vector3(0.06, 0.3, 0.06), Color("e0d6c6"))
		"tree":
			_god_meshes[kind] = streamer._tree_mesh
			return streamer._tree_mesh
		_:
			_god_meshes[kind] = streamer._rock_mesh
			return streamer._rock_mesh
	var m := mb.build()
	_god_meshes[kind] = m
	return m


## شعلهٔ ساده روی درخت در حال سوختن: دو جعبهٔ نارنجی روشن و یک نور؛ در _update_god سوسو می‌زند.
func _make_flame() -> Node3D:
	var f := Node3D.new()
	f.name = "Fire"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.45, 0.08)
	for i in range(2):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 1.4, 0.9) * (1.0 - 0.35 * float(i))
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(0.0, 1.6 + 0.7 * float(i), 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.omni_range = 9.0
	l.light_energy = 1.6
	l.position = Vector3(0.0, 2.2, 0.0)
	f.add_child(l)
	return f


func _sync_nfire() -> void:
	for key in _nfire_nodes.keys():
		if not client.nfire.has(key):
			_nfire_nodes[key].queue_free()
			_nfire_nodes.erase(key)
	for key in client.nfire:
		if _nfire_nodes.has(key):
			continue
		var parts: PackedStringArray = str(key).split(",")
		var n: Dictionary = world.resource_in_cell(int(parts[0]), int(parts[1]))
		if n.is_empty():
			continue
		var f := _make_flame()
		f.position = Vector3(float(n["x"]), float(n["y"]) - 0.1, float(n["z"]))
		add_child(f)
		_nfire_nodes[key] = f


func _sync_god() -> void:
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	var seen := {}
	for e in client.god_list:
		var id := int(e[0])
		seen[id] = true
		var kind := str(e[1])
		var gx := float(e[2])
		var gz := float(e[3])
		var node: MeshInstance3D = god_nodes.get(id)
		if node == null:
			node = MeshInstance3D.new()
			node.mesh = _god_mesh(kind)
			node.material_override = _god_mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position = Vector3(gx, world.height_at(gx, gz) - 0.1, gz)
			node.set_meta("kind", kind)
			add_child(node)
			god_nodes[id] = node
		node.set_meta("tx", gx)
		node.set_meta("tz", gz)
		node.scale = Vector3.ONE * (0.6 if e.size() > 5 and int(e[5]) == 1 else 1.0)   # توله کوچک‌تر است
		var burning: bool = e.size() > 4 and int(e[4]) == 1
		var flame: Node = node.get_node_or_null("Fire")
		if burning and flame == null:
			node.add_child(_make_flame())
		elif not burning and flame != null:
			flame.queue_free()
	for id in god_nodes.keys():
		if not seen.has(id):
			god_nodes[id].queue_free()
			god_nodes.erase(id)


## قطار خودکار: موقعیت از چیدمان ریل‌ها و ساعت مشترک سرور محاسبه می‌شود (بدون ارسال موقعیت).
## قطارها شیء مشترک جهان‌اند؛ ظاهرشان فقط روی دستگاه خود بازیکن عوض می‌شود (docs/MONETIZATION.md A2b).
var train_look: Dictionary = VehicleSkins.default_look()


func _make_train_meshes() -> void:
	var tc: Dictionary = VehicleSkins.colors(train_look, "train")
	var a := MeshBuilder.new()
	a.add_box(Vector3(0, 0.55, 0), Vector3(0.9, 0.6, 1.5), tc["color"])
	a.add_box(Vector3(0, 1.05, -0.35), Vector3(0.8, 0.5, 0.6), Color("ece3d0"))
	a.add_box(Vector3(0, 1.0, 0.4), Vector3(0.3, 0.5, 0.3), Color("3a3a40"))
	_train_mesh_loco = a.build()
	var b := MeshBuilder.new()
	b.add_box(Vector3(0, 0.55, 0), Vector3(0.9, 0.6, 1.3), tc["accent"])
	b.add_box(Vector3(0, 0.95, 0), Vector3(0.8, 0.2, 1.1), Color("d9b45a"))
	_train_mesh_wagon = b.build()


## ظاهر قطار را عوض می‌کند و قطارهای موجود را همان لحظه بازسازی می‌کند.
func apply_train_look(look: Dictionary) -> void:
	train_look = VehicleSkins.sanitize(look)
	_make_train_meshes()
	for grp in train_nodes:
		for k in range(grp.size()):
			grp[k].mesh = _train_mesh_loco if k == 0 else _train_mesh_wagon


func _sync_trains() -> void:
	var lines: Array = client.mirror.train_lines()
	if lines.size() != _train_line_count or train_nodes.size() != lines.size():
		for grp in train_nodes:
			for n in grp:
				n.queue_free()
		train_nodes.clear()
		_train_line_count = lines.size()
		if _train_mesh_loco == null:
			_make_train_meshes()
		if _god_mat == null:
			_god_mat = MeshBuilder.material()
		for _i in range(lines.size()):
			var grp: Array = []
			for k in range(1 + FWConst.TRAIN_WAGONS):
				var node := MeshInstance3D.new()
				node.mesh = _train_mesh_loco if k == 0 else _train_mesh_wagon
				node.material_override = _god_mat
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
				grp.append(node)
			train_nodes.append(grp)
	var clock: float = client.train_clock_now()
	for i in range(lines.size()):
		var grp: Array = train_nodes[i]
		var dist: float = RailNetwork.loco_dist(lines[i], clock)
		for k in range(grp.size()):
			var pose: Vector3 = RailNetwork.position_on(lines[i], dist - float(k) * FWConst.TRAIN_CAR_GAP)
			var node: Node3D = grp[k]
			node.position = Vector3(pose.x, float(maxi(0, int(floor(world.height_at(pose.x, pose.y))))) + 0.1, pose.y)
			node.rotation.y = pose.z
	if client.riding and mode == "life" and inside_id == 0:
		_ride_follow(lines, clock)


## سوار قطار: بازیکن را روی واگنش نگه می‌دارد (همان فرمول سرور)؛ حرکت و ارسال موقعیت متوقف است.
func _ride_follow(lines: Array, clock: float) -> void:
	var li: int = client.train_line
	if li < 0 or li >= lines.size():
		return
	var pose: Vector3 = RailNetwork.car_pose(lines[li], clock, client.train_car)
	my_pos = Vector3(pose.x, client.mirror.ground_height(pose.x, pose.y, my_pos.y), pose.y)
	my_yaw = pose.z
	my_alt = 0.0
	var seat_y: float = float(maxi(0, int(floor(world.height_at(pose.x, pose.y))))) + 0.65
	my_avatar.position = Vector3(pose.x, seat_y, pose.y)
	my_avatar.target = my_avatar.position
	my_avatar.target_yaw = my_yaw


func _sync_coins() -> void:
	for n in coin_nodes:
		n.queue_free()
	coin_nodes.clear()
	for n in obs_nodes:
		n.queue_free()
	obs_nodes.clear()
	if _ball_node != null:
		_ball_node.queue_free()
		_ball_node = null
	if not bool(client.minigame.get("active", false)):
		for fn in foe_nodes:
			fn.queue_free()
		foe_nodes.clear()
		return
	_sync_foes()
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	if client.minigame.has("ball"):
		if _ball_mesh == null:
			var bm2 := MeshBuilder.new()
			bm2.add_box(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), Color("f4f4f4"))
			bm2.add_box(Vector3(0, 0.45, 0), Vector3(0.95, 0.35, 0.35), Color("2a2a2a"))
			_ball_mesh = bm2.build()
		_ball_node = MeshInstance3D.new()
		_ball_node.mesh = _ball_mesh
		_ball_node.material_override = _god_mat
		_ball_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ball_node)
		_update_ball()
	if _obs_mesh == null:
		var ob := MeshBuilder.new()
		ob.add_box(Vector3(0, 0.7, 0), Vector3(1.3, 1.4, 1.3), Color("e0503c"))
		ob.add_box(Vector3(0, 1.5, 0), Vector3(0.7, 0.3, 0.7), Color("ffd24a"))
		_obs_mesh = ob.build()
	for d in client.minigame.get("obs", []):
		var onode := MeshInstance3D.new()
		onode.mesh = _obs_mesh
		onode.material_override = _god_mat
		onode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(onode)
		obs_nodes.append(onode)
	_update_obstacles()
	_update_ball()
	if _coin_mesh == null:
		var mb := MeshBuilder.new()
		mb.add_box(Vector3(0, 0.9, 0), Vector3(0.5, 0.5, 0.12), Color("ffd24a"))
		mb.add_box(Vector3(0, 0.9, 0), Vector3(0.3, 0.3, 0.16), Color("fff1a8"))
		_coin_mesh = mb.build()
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	for c in client.minigame.get("coins", []):
		var node := MeshInstance3D.new()
		node.mesh = _coin_mesh
		node.material_override = _god_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(float(c[0]), world.height_at(float(c[0]), float(c[1])), float(c[1]))
		if client.minigame.get("coins", []).size() <= 3 and (not bool(client.minigame.get("adv", false)) or int(client.minigame.get("left", 0)) == 0):
			if _beacon_mesh == null:
				var bm := MeshBuilder.new()
				bm.add_box(Vector3(0, 12.0, 0), Vector3(0.7, 24.0, 0.7), Color("ffd24a"))
				bm.add_box(Vector3(0, 0.15, 0), Vector3(3.0, 0.3, 3.0), Color("fff1a8"))
				_beacon_mesh = bm.build()
			var beacon := MeshInstance3D.new()
			beacon.mesh = _beacon_mesh
			beacon.material_override = _god_mat
			beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(beacon)
		add_child(node)
		coin_nodes.append(node)


## موانع پارکور: موقعیت فقط تابعی از ساعت دور است؛ ساعت سرور هنگام آخرین وضعیت + زمان محلی سپری‌شده.
## دشمن‌ها: به تعداد فعلی گره می‌سازد/حذف می‌کند و هر فریم نرم به موقعیت سرور می‌برد.
func _sync_foes() -> void:
	var foes: Array = client.minigame.get("foes", [])
	if _foe_mesh == null:
		var fm := MeshBuilder.new()
		fm.add_box(Vector3(0, 0.9, 0), Vector3(0.9, 1.4, 0.7), Color("b03030"))
		fm.add_box(Vector3(0, 1.8, 0), Vector3(0.6, 0.6, 0.6), Color("8a1f1f"))
		_foe_mesh = fm.build()
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	while foe_nodes.size() < foes.size():
		var n := MeshInstance3D.new()
		n.mesh = _foe_mesh
		n.material_override = _god_mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		foe_nodes.append(n)
		var f0: Array = foes[foe_nodes.size() - 1]
		n.position = Vector3(float(f0[0]), world.height_at(float(f0[0]), float(f0[1])), float(f0[1]))
	while foe_nodes.size() > foes.size():
		foe_nodes.pop_back().queue_free()


## دشمنان وحشی: گره‌ها را با فهرست سرور هماهنگ می‌کند (ساخت/حذف)؛ حرکت نرم در _update_wild.
func _sync_wild() -> void:
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	if _wild_meshes.is_empty():
		var wm := MeshBuilder.new()   # گرگ: بدن کشیده و خاکستری
		wm.add_box(Vector3(0, 0.5, 0), Vector3(0.5, 0.55, 1.1), Color("7a7a82"))
		wm.add_box(Vector3(0, 0.75, 0.6), Vector3(0.4, 0.4, 0.45), Color("5c5c63"))
		_wild_meshes["wolf"] = wm.build()
		var gm := MeshBuilder.new()   # غول: قامت بلند و سبز تیره
		gm.add_box(Vector3(0, 1.0, 0), Vector3(1.0, 1.6, 0.7), Color("3f6b3a"))
		gm.add_box(Vector3(0, 2.0, 0), Vector3(0.65, 0.65, 0.65), Color("2c4d29"))
		_wild_meshes["ghoul"] = gm.build()
		var sk := MeshBuilder.new()   # اسکلت: قامت باریک و استخوانی
		sk.add_box(Vector3(0, 0.9, 0), Vector3(0.45, 1.1, 0.3), Color("d8d4c4"))
		sk.add_box(Vector3(0, 1.7, 0), Vector3(0.45, 0.45, 0.45), Color("ece8da"))
		_wild_meshes["skeleton"] = sk.build()
		var al := MeshBuilder.new()   # بیگانه: بدن سبز باریک، سر درشت و چشم‌های سیاه
		al.add_box(Vector3(0, 0.8, 0), Vector3(0.5, 0.9, 0.35), Color("5fd3a0"))
		al.add_box(Vector3(0, 1.55, 0), Vector3(0.8, 0.7, 0.7), Color("7be8b8"))
		al.add_box(Vector3(-0.2, 1.6, 0.36), Vector3(0.2, 0.14, 0.05), Color("101820"))
		al.add_box(Vector3(0.2, 1.6, 0.36), Vector3(0.2, 0.14, 0.05), Color("101820"))
		_wild_meshes["alien"] = al.build()
		var wd := MeshBuilder.new()   # نگهبان بزرگ: غول سنگی با چشم سرخ
		wd.add_box(Vector3(0, 1.4, 0), Vector3(1.6, 2.2, 1.0), Color("4a4f5c"))
		wd.add_box(Vector3(0, 2.9, 0), Vector3(1.0, 0.9, 0.9), Color("353944"))
		wd.add_box(Vector3(0, 2.95, 0.46), Vector3(0.7, 0.14, 0.05), Color("ff3b30"))
		_wild_meshes["warden"] = wd.build()
		var uf := MeshBuilder.new()   # کشتی بیگانه: بشقاب نقره‌ای با گنبد سبز و چراغ‌های زیرین
		uf.add_box(Vector3(0, 0.0, 0), Vector3(3.6, 0.35, 3.6), Color("aab4c4"))
		uf.add_box(Vector3(0, 0.3, 0), Vector3(2.2, 0.35, 2.2), Color("7f8ba0"))
		uf.add_box(Vector3(0, 0.75, 0), Vector3(1.3, 0.5, 1.3), Color("7be8b8"))
		uf.add_box(Vector3(-1.2, -0.25, 0), Vector3(0.3, 0.15, 0.3), Color("ffe36b"))
		uf.add_box(Vector3(1.2, -0.25, 0), Vector3(0.3, 0.15, 0.3), Color("ffe36b"))
		uf.add_box(Vector3(0, -0.25, 1.2), Vector3(0.3, 0.15, 0.3), Color("ffe36b"))
		_wild_meshes["ufo"] = uf.build()
	var alive: Dictionary = {}
	for m in client.wild:
		var id: int = int(m[0])
		alive[id] = true
		if not wild_nodes.has(id):
			var n := MeshInstance3D.new()
			n.mesh = _wild_meshes.get(str(m[1]), _wild_meshes["wolf"])
			n.material_override = _god_mat
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			n.position = _wild_pos(float(m[2]), float(m[3]))
			wild_nodes[id] = n
	for id in wild_nodes.keys():
		if not alive.has(id):
			wild_nodes[id].queue_free()
			wild_nodes.erase(id)


## موقعیت دشمن: داخل معدن مختصات محلی معدن است؛ بیرون مختصات جهان.
func _wild_pos(x: float, z: float) -> Vector3:
	if client.mine_id != "":
		return mine_view.to_world(x, z)
	return Vector3(x, world.height_at(x, z), z)


func _update_wild(dt: float) -> void:
	for m in client.wild:
		var n: Node3D = wild_nodes.get(int(m[0]))
		if n == null:
			continue
		var cur: Vector3 = n.position
		var tgt: Vector3 = _wild_pos(float(m[2]), float(m[3]))
		var nx: float = lerpf(cur.x, tgt.x, minf(dt * 8.0, 1.0))
		var nz: float = lerpf(cur.z, tgt.z, minf(dt * 8.0, 1.0))
		var dir := Vector2(tgt.x - cur.x, tgt.z - cur.z)
		if dir.length() > 0.05:
			n.rotation.y = atan2(dir.x, dir.y)
		var ny: float = tgt.y if client.mine_id != "" else world.height_at(nx, nz)
		if str(m[1]) == "ufo":
			ny += FWConst.UFO_ALTITUDE + sin(Time.get_ticks_msec() / 400.0 + float(m[0])) * 0.4   # شناور در آسمان
		n.position = Vector3(nx, ny, nz)


func _update_foes(dt: float) -> void:
	var foes: Array = client.minigame.get("foes", [])
	for i in mini(foe_nodes.size(), foes.size()):
		var tx: float = float(foes[i][0])
		var tz: float = float(foes[i][1])
		var cur: Vector3 = foe_nodes[i].position
		var nx: float = lerpf(cur.x, tx, minf(dt * 8.0, 1.0))
		var nz: float = lerpf(cur.z, tz, minf(dt * 8.0, 1.0))
		foe_nodes[i].position = Vector3(nx, world.height_at(nx, nz), nz)


## توپ: موقعیت آخرین وضعیت سرور + حرکت پیش‌بینی‌شده با سرعت (حداکثر ۰٫۳ ثانیه) تا نرم دیده شود.
func _update_ball() -> void:
	if _ball_node == null or not client.minigame.has("ball"):
		return
	var b: Array = client.minigame["ball"]
	var el: float = minf(Time.get_ticks_msec() / 1000.0 - client.minigame_stamp, 0.3)
	var x: float = float(b[0]) + float(b[2]) * el
	var z: float = float(b[1]) + float(b[3]) * el
	_ball_node.position = Vector3(x, world.height_at(x, z), z)
	_ball_node.rotation.x += 0.2


func _update_obstacles() -> void:
	if obs_nodes.is_empty():
		return
	var defs: Array = client.minigame.get("obs", [])
	var clock: float = float(client.minigame.get("el", 0.0)) + (Time.get_ticks_msec() / 1000.0 - client.minigame_stamp)
	for i in mini(obs_nodes.size(), defs.size()):
		var p: Vector2 = Arenas.obstacle_pos(defs[i], clock)
		obs_nodes[i].position = Vector3(p.x, world.height_at(p.x, p.y), p.y)


func _sync_race() -> void:
	for n in race_nodes:
		n.queue_free()
	race_nodes.clear()
	if not client.race_active():
		return
	if _race_mesh_next == null:
		var a := MeshBuilder.new()
		a.add_box(Vector3(-1.2, 2.0, 0), Vector3(0.3, 4.0, 0.3), Color("ffd24a"))
		a.add_box(Vector3(1.2, 2.0, 0), Vector3(0.3, 4.0, 0.3), Color("ffd24a"))
		a.add_box(Vector3(0, 4.0, 0), Vector3(2.7, 0.35, 0.3), Color("ffd24a"))
		_race_mesh_next = a.build()
		var b := MeshBuilder.new()
		b.add_box(Vector3(-1.2, 1.5, 0), Vector3(0.25, 3.0, 0.25), Color("6f8fb8"))
		b.add_box(Vector3(1.2, 1.5, 0), Vector3(0.25, 3.0, 0.25), Color("6f8fb8"))
		b.add_box(Vector3(0, 3.0, 0), Vector3(2.65, 0.3, 0.25), Color("6f8fb8"))
		_race_mesh_other = b.build()
	if _god_mat == null:
		_god_mat = MeshBuilder.material()
	var nxt: int = int(client.race.get("next", 0))
	var pts: Array = client.race.get("pts", [])
	for i in range(nxt, pts.size()):
		var node := MeshInstance3D.new()
		node.mesh = _race_mesh_next if i == nxt else _race_mesh_other
		node.material_override = _god_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var gx := float(pts[i][0])
		var gz := float(pts[i][1])
		node.position = Vector3(gx, FWConst.SEA_LEVEL if bool(client.race.get("boat", false)) else world.height_at(gx, gz), gz)
		var prev: Vector2 = Vector2(float(pts[i - 1][0]), float(pts[i - 1][1])) if i > 0 else Vector2(my_pos.x, my_pos.z)
		node.rotation.y = atan2(gx - prev.x, gz - prev.y)
		add_child(node)
		race_nodes.append(node)


func _update_disaster(dt: float) -> void:
	var kind: String = client.disaster_kind()
	_flash = maxf(0.0, _flash - dt * 4.0)
	if kind == "storm" and randf() < dt * 0.3:
		_flash = 1.0
	if kind == "invasion" and randf() < dt * 0.15:
		_flash = 0.5   # برق‌های کوتاه از فرود کشتی‌های بیگانه
	cam.shake = 0.12 if kind == "quake" else (0.04 if kind == "invasion" else 0.0)


func _update_god(dt: float) -> void:
	_update_disaster(dt)
	for n in coin_nodes:
		n.rotation.y += dt * 3.0
	var flick: float = Time.get_ticks_msec() / 1000.0
	for f in _nfire_nodes.values():
		f.scale = Vector3.ONE * (1.0 + 0.25 * sin(flick * 14.0 + f.position.x))
	for node in god_nodes.values():
		var flame: Node3D = node.get_node_or_null("Fire")
		if flame != null:
			flame.scale = Vector3.ONE * (1.0 + 0.25 * sin(flick * 14.0 + node.position.x))
		if not FWConst.is_animal(str(node.get_meta("kind"))):
			continue
		var tx: float = float(node.get_meta("tx"))
		var tz: float = float(node.get_meta("tz"))
		var cur := Vector2(node.position.x, node.position.z)
		var tgt := Vector2(tx, tz)
		if cur.distance_to(tgt) > 0.02:
			var nxt: Vector2 = cur.move_toward(tgt, FWConst.animal_speed(str(node.get_meta("kind"))) * 1.3 * dt)
			node.rotation.y = lerp_angle(node.rotation.y, atan2(nxt.x - cur.x, nxt.y - cur.y), minf(dt * 8.0, 1.0))
			node.position = Vector3(nxt.x, world.height_at(nxt.x, nxt.y) - 0.05, nxt.y)


func _sync_remote(_dt: float) -> void:
	_update_god(_dt)
	for pname in client.players:
		if pname == client.my_name:
			continue
		var data: Dictionary = client.players[pname]
		var av = avatars.get(pname)
		if av == null:
			av = Avatar.new()
			add_child(av)
			av.setup(pname, Avatar.color_for(pname), false)
			var first_pos: Vector3 = data["pos"]
			if str(data.get("mine", "")) != "":
				first_pos = mine_view.to_world(first_pos.x, first_pos.z)
			av.teleport_to(first_pos)
			av.set_meta("space", str(data.get("mine", "")))
			avatars[pname] = av
		if data["role"] != FWConst.ROLE_PLAYER:
			av.label.modulate = Color("ffd24a")
		# بازیکن داخل معدن مختصات محلی دارد؛ فقط کسانی که در همان معدن‌اند دیده می‌شوند.
		var their_mine: String = str(data.get("mine", ""))
		var rpos: Vector3 = data["pos"]
		if their_mine != "":
			rpos = mine_view.to_world(rpos.x, rpos.z)
		if str(av.get_meta("space", "")) != their_mine:
			av.set_meta("space", their_mine)
			av.teleport_to(rpos)
		av.target = rpos + Vector3(0.0, float(data.get("alt", 0.0)), 0.0)
		av.target_yaw = data["yaw"]
		av.set_boat(bool(data.get("boat", false)))
		av.set_horse(bool(data.get("horse", false)))
		av.set_car(bool(data.get("car", false)))
		av.visible = int(data.get("inside", 0)) == 0 and their_mine == client.mine_id
	for pname in avatars.keys():
		if not client.players.has(pname):
			avatars[pname].queue_free()
			avatars.erase(pname)
	var live := {}
	for n in client.npcs:
		live[int(n[0])] = true
	for dead in npc_avatars.keys():
		if not live.has(dead):   # از محدودهٔ همگام‌سازی بیرون رفته یا حذف شده
			npc_avatars[dead].queue_free()
			npc_avatars.erase(dead)
	for n in client.npcs:
		var nid := int(n[0])
		var nv = npc_avatars.get(nid)
		var npos := Vector3(float(n[1]), world.height_at(float(n[1]), float(n[2])), float(n[2]))
		if nv == null:
			nv = Avatar.new()
			add_child(nv)
			nv.setup(str(n[4]), Color.from_hsv(float(nid) * 0.19, 0.25, 0.8), true)
			nv.teleport_to(npos)
			npc_avatars[nid] = nv
		var old: Vector3 = nv.target
		if Vector2(old.x, old.z).distance_to(Vector2(npos.x, npos.z)) > 0.05:
			nv.target_yaw = atan2(npos.x - old.x, npos.z - old.z)
		nv.target = npos
		nv.visible = n.size() < 6 or int(n[5]) == 0   # ساکن خوابیده «داخل خانه» است
		if ai_markers and n.size() > 7:
			nv.sub_label.text = ai_marker_text(str(n[7]))
		else:
			nv.sub_label.text = Loc.t("state_" + str(n[3]))


## متن نشانگر بالای سر شخصیت مستقل: آیکن + کار فعلی (کد «کد» یا «کد:نوع ساختمان»).
static func ai_marker_text(act: String) -> String:
	var parts := act.split(":")
	var code: String = parts[0]
	var icon: String = {"build": "🔨", "gather": "⛏", "collect": "📦", "sell_all": "💰", "explore": "🧭", "wait": "💤", "think": "💭", "march": "⚔", "retreat": "🏳", "night_flee": "🏃", "night_fight": "🗡", "night_shelter": "🛖", "off": "⏸"}.get(code, "•")
	var t: String = Loc.t("ai_act_" + code)
	if code == "build" and parts.size() > 1 and Loc.t("type_" + parts[1]) != "type_" + parts[1]:
		t += " " + Loc.t("type_" + parts[1])
	return icon + " " + t


## شفافیت نام NPC بر حسب فاصله: ۱ تا ۶۰٪ فاصلهٔ مجاز، سپس خطی تا ۰ در فاصلهٔ مجاز.
static func npc_label_alpha(dist: float, limit: float) -> float:
	var start := limit * 0.6
	return clampf((limit - dist) / maxf(limit - start, 0.001), 0.0, 1.0)


func _update_label_visibility() -> void:
	var f: Vector3 = cam.focus
	var limit: float = 38.0 if mode == "life" else cam.world_distance * 0.9
	for id in building_nodes:
		var node: Node3D = building_nodes[id]
		var show: bool = Vector2(node.position.x, node.position.z).distance_to(Vector2(f.x, f.z)) < limit
		for c in node.get_children():
			if c is Label3D:
				c.visible = show
	for av in avatars.values():
		av.label.visible = av.position.distance_to(f) < 70.0 or mode == "world"
	# نام NPCهای دور به‌تدریج محو می‌شود (از ۶۰٪ تا ۱۰۰٪ فاصلهٔ مجاز)، نه ناگهانی.
	var npc_end: float = 45.0 if mode == "life" else cam.world_distance * 0.9
	for nv in npc_avatars.values():
		var a := npc_label_alpha(nv.position.distance_to(f), npc_end)
		for l in [nv.label, nv.sub_label]:
			if l != null:
				l.visible = a > 0.01
				l.modulate.a = a


func _update_sky(h: float) -> void:
	var day := clampf(sin((h - 6.0) / 12.0 * PI), -1.0, 1.0)
	var light := clampf(day * 1.6, 0.0, 1.0)
	var dusk := clampf(1.0 - absf(day) / 0.4, 0.0, 1.0)
	var elev := lerpf(38.0, 68.0, clampf(day, 0.0, 1.0)) if day > 0.0 else 38.0
	var az := lerpf(-100.0, 100.0, clampf((h - 6.0) / 12.0, 0.0, 1.0))
	sun.rotation_degrees = Vector3(-elev, az, 0.0)
	var day_col := Color(1.0, 0.97, 0.9)
	var dusk_col := Color(1.0, 0.7, 0.45)
	var night_col := Color(0.45, 0.55, 1.0)
	var col := night_col.lerp(day_col, light).lerp(dusk_col, dusk * 0.6 * light)
	sun.light_color = col
	var qi_l := clampi(quality, 0, QUALITY_MAX)
	sun.light_energy = lerpf(0.2, 0.85, light) * _weather_light() * Q_SUN_MULT[qi_l]
	var top := Color(0.02, 0.03, 0.09).lerp(Color(0.26, 0.52, 0.88), light)
	var horizon := Color(0.05, 0.07, 0.15).lerp(Color(0.7, 0.84, 0.95), light).lerp(Color(0.96, 0.58, 0.34), dusk * 0.7)
	if str(client.mirror.world.climate) == "moon":
		# ماه: بدون جو، آسمان همیشه تقریباً سیاه با افق خاکستری تیره (نور خورشید همان است)
		top = Color(0.005, 0.006, 0.02).lerp(Color(0.02, 0.03, 0.08), light)
		horizon = Color(0.03, 0.035, 0.06).lerp(Color(0.2, 0.22, 0.3), light)
	if str(client.mirror.world.climate) == "fantasy":
		# فانتزی: آسمان بنفش-صورتی (نور خورشید همان است)
		top = Color(0.1, 0.06, 0.2).lerp(Color(0.5, 0.42, 0.9), light)
		horizon = Color(0.18, 0.1, 0.28).lerp(Color(0.95, 0.72, 0.9), light)
	elif str(client.mirror.world.climate) == "war":
		# جنگ: آسمان دودآلود خاکستری-قهوه‌ای
		top = Color(0.04, 0.04, 0.05).lerp(Color(0.42, 0.4, 0.4), light)
		horizon = Color(0.08, 0.07, 0.07).lerp(Color(0.62, 0.52, 0.45), light)
	elif str(client.mirror.world.climate) == "mars":
		# مریخ: آسمان کم‌رنگ کهربایی-صورتی (جو نازک و غبارآلود)
		top = Color(0.05, 0.03, 0.04).lerp(Color(0.62, 0.45, 0.38), light)
		horizon = Color(0.1, 0.06, 0.05).lerp(Color(0.88, 0.62, 0.45), light)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon
	sky_mat.ground_bottom_color = top.darkened(0.3)
	env.ambient_light_color = Color(0.13, 0.17, 0.32).lerp(Color(0.62, 0.68, 0.78), light)
	env.ambient_light_energy = lerpf(0.9, 0.7, light) * Q_AMBIENT_MULT[qi_l]
	env.fog_light_color = horizon
	var day_now := light > 0.3
	if day_now != _is_daytime:
		_is_daytime = day_now
		_update_motes()
