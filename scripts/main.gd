extends Node3D

const CarController = preload("res://scripts/car_controller.gd")
const MobileHud = preload("res://scripts/mobile_hud.gd")
const WorldRegions = preload("res://scripts/world_regions.gd")
const MissionManager = preload("res://scripts/mission_manager.gd")

var _generated_world: Node3D
var _npcs: Array[Node3D] = []
var _npc_dialogue_labels: Array[Label3D] = []
var _npc_directions: Array[float] = []
var _traffic_npcs: Array[Node3D] = []
var _traffic_speeds: Array[float] = []
var _traffic_wheels: Array[Array] = []
var graphics_quality: int = 0
var optimization_mode: int = 2
var world_size: int = 0
var npc_count: int = 0
var camera_distance: int = 1

func _ready() -> void:
	_setup_input()
	if not Localization.language_changed.is_connected(_refresh_npc_dialogues):
		Localization.language_changed.connect(_refresh_npc_dialogues)

	# Create the player camera and HUD before generating the world. If a
	# world-generation step fails on a device, the title menu remains visible
	# instead of leaving the player on an empty clear-color screen.
	var car = CarController.new()
	car.name = "PlayerCar"
	add_child(car)
	car.position = Vector3(0, 1.1, 30)

	var hud = CanvasLayer.new()
	hud.name = "MobileHUD"
	add_child(hud)
	var mobile_hud = MobileHud.new()
	hud.add_child(mobile_hud)
	mobile_hud.set_car(car)

	var missions = MissionManager.new()
	missions.name = "MissionManager"
	add_child(missions)
	missions.set_player(car)

	_build_world()

func _setup_input() -> void:
	_add_key_action("accelerate", [KEY_W, KEY_UP])
	_add_key_action("brake", [KEY_S, KEY_DOWN])
	_add_key_action("steer_left", [KEY_A, KEY_LEFT])
	_add_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_key_action("handbrake", [KEY_SPACE])
	_add_key_action("toggle_transmission", [KEY_B])
	_add_key_action("toggle_map", [KEY_M])
	for action in ["ui_cancel", "open_garage"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_joy_button_action("ui_cancel", 6) # Start/Menu
	_add_joy_button_action("open_garage", 8) # R3: abre a garagem
	_add_joy_button_action("toggle_transmission", 3) # Y no Xbox / Triângulo no PlayStation
	_add_joy_button_action("ui_accept", 0) # X/Cross seleciona
	_add_joy_button_action("ui_up", 11)
	_add_joy_button_action("ui_down", 12)
	_add_joy_button_action("toggle_map", 12) # Direcional para baixo abre o mapa durante a direção
	_add_joy_button_action("ui_left", 13)
	_add_joy_button_action("ui_right", 14)
	_add_joy_axis_action("ui_left", 0, -1.0)
	_add_joy_axis_action("ui_right", 0, 1.0)
	_add_joy_axis_action("ui_up", 1, -1.0)
	_add_joy_axis_action("ui_down", 1, 1.0)

func _add_joy_axis_action(action: String, axis_number: int, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis_number
	event.axis_value = direction
	if not InputMap.action_get_events(action).any(func(existing): return existing is InputEventJoypadMotion and existing.axis == axis_number and signf(existing.axis_value) == direction):
		InputMap.action_add_event(action, event)

func _add_joy_button_action(action: String, button_index: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button_index
	if not InputMap.action_get_events(action).any(func(existing): return existing is InputEventJoypadButton and existing.button_index == button_index):
		InputMap.action_add_event(action, event)

func _process(_delta: float) -> void:
	var car = get_node_or_null("PlayerCar")
	if car != null and car.global_position.y < -5.0 and car.has_method("respawn_to"):
		car.call("respawn_to")
	_update_npcs(_delta)
	_update_traffic_npcs(_delta)

func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func apply_settings(new_graphics: int, new_world_size: int, new_npc_count: int, new_camera_distance: int = 1, new_optimization: int = 1) -> void:
	var rebuild_world: bool = graphics_quality != clampi(new_graphics, 0, 2) or optimization_mode != clampi(new_optimization, 0, 2) or world_size != clampi(new_world_size, 0, 2) or npc_count != clampi(new_npc_count, 0, 10)
	graphics_quality = clampi(new_graphics, 0, 2)
	optimization_mode = clampi(new_optimization, 0, 2)
	world_size = clampi(new_world_size, 0, 2)
	npc_count = clampi(new_npc_count, 0, 10)
	camera_distance = clampi(new_camera_distance, 0, 2)
	var car = get_node_or_null("PlayerCar")
	if car != null and car.has_method("set_camera_distance"):
		car.call("set_camera_distance", camera_distance)
	# Changing only the camera no longer rebuilds the entire map.
	if rebuild_world:
		_build_world()

func _build_world() -> void:
	if _generated_world != null and is_instance_valid(_generated_world):
		_generated_world.queue_free()
	_generated_world = Node3D.new()
	_generated_world.name = "GeneratedWorld"
	add_child(_generated_world)
	_npcs.clear()
	_npc_dialogue_labels.clear()
	_npc_directions.clear()
	_traffic_npcs.clear()
	_traffic_speeds.clear()
	_traffic_wheels.clear()

	var extent: float = [520.0, 700.0, 900.0][world_size]
	var ground_width: float = extent * 2.0 + 40.0
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	_generated_world.add_child(ground_body)
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ground_width, ground_width)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.20, 0.38, 0.18)
	ground_material.roughness = 1.0
	ground_mesh.material_override = ground_material
	ground_body.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(ground_width, 0.2, ground_width)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground_body.add_child(ground_collision)

	_add_road_segment(Vector3(0, 0.02, 0), Vector3(32, 0.12, 420))
	_add_road_segment(Vector3(0, 0.025, -205), Vector3(230, 0.12, 24))
	var branch_length: float = minf(180.0, (extent - 220.0) * 2.0)
	_add_road_segment(Vector3(108, 0.025, -205), Vector3(24, 0.12, branch_length))
	_add_road_segment(Vector3(-108, 0.025, -205), Vector3(24, 0.12, branch_length))
	_add_road_markings()
	_add_road_edge_details()

	# Trees stay beside the road; no trees are placed in the middle of the route.
	var tree_step: int = [48, 72, 112][optimization_mode]
	for z in range(-240, 241, tree_step):
		_add_tree(-25.0, float(z))
		_add_tree(25.0, float(z))
	for x in range(-360, 361, tree_step):
		_add_tree(float(x), -255.0)
		_add_tree(float(x), 255.0)
	for z in range(-600, 601, tree_step * 2):
		_add_tree(-300.0, float(z))
		_add_tree(300.0, float(z))

	if optimization_mode < 2:
		_add_field_vegetation(extent)
	WorldRegions.build(_generated_world, extent, optimization_mode >= 2)

	_add_map_fences(extent)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25 if graphics_quality > 0 else 0.9
	sun.shadow_enabled = graphics_quality >= 1
	sun.directional_shadow_max_distance = [25.0, 45.0, 75.0][graphics_quality]
	_generated_world.add_child(sun)

	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.32, 0.58)
	sky_material.sky_horizon_color = Color(0.62, 0.78, 0.91)
	sky_material.ground_bottom_color = Color(0.16, 0.20, 0.16)
	sky_material.ground_horizon_color = Color(0.58, 0.64, 0.62)
	sky_material.sun_angle_max = 18.0
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = graphics_quality >= 1
	environment.fog_light_color = Color(0.66, 0.75, 0.82)
	environment.fog_density = 0.0012 if graphics_quality == 2 else 0.0007
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	world_env.environment = environment
	_generated_world.add_child(world_env)

	if optimization_mode < 2:
		_create_walking_npcs()
		_create_traffic_npcs()


func _add_road_edge_details() -> void:
	# Acostamentos discretos e faixas de alerta nas bordas da avenida.
	var shoulder_mat := StandardMaterial3D.new()
	shoulder_mat.albedo_color = Color(0.22, 0.23, 0.22)
	shoulder_mat.roughness = 1.0
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color(0.72, 0.73, 0.68)
	curb_mat.roughness = 0.92
	var rumble_mat := StandardMaterial3D.new()
	rumble_mat.albedo_color = Color(0.78, 0.76, 0.68)
	rumble_mat.roughness = 1.0
	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var shoulder_mesh := BoxMesh.new()
		shoulder_mesh.size = Vector3(1.1, 0.025, 420.0)
		shoulder.mesh = shoulder_mesh
		shoulder.position = Vector3(side * 16.55, 0.092, 0.0)
		shoulder.material_override = shoulder_mat
		_generated_world.add_child(shoulder)
		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.12, 0.035, 420.0)
		edge.mesh = edge_mesh
		edge.position = Vector3(side * 15.85, 0.11, 0.0)
		edge.material_override = curb_mat
		_generated_world.add_child(edge)
		for z in range(-198, 205, 12):
			var rumble := MeshInstance3D.new()
			var rumble_mesh := BoxMesh.new()
			rumble_mesh.size = Vector3(0.24, 0.025, 5.0)
			rumble.mesh = rumble_mesh
			rumble.position = Vector3(side * 14.35, 0.112, float(z))
			rumble.material_override = rumble_mat
			_generated_world.add_child(rumble)
	# Faixas de retenção antes da área do festival e da vila.
	for x in range(-108, 109, 18):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.20, 0.03, 7.0)
		stripe.mesh = stripe_mesh
		stripe.position = Vector3(float(x), 0.115, -190.0)
		stripe.material_override = curb_mat
		_generated_world.add_child(stripe)

func _add_map_fences(extent: float) -> void:
	var fence_material := StandardMaterial3D.new()
	fence_material.albedo_color = Color(0.48, 0.53, 0.57)
	fence_material.metallic = 0.82
	fence_material.roughness = 0.3
	_add_fence_line(Vector3(0, 0, -extent), extent * 2.0, true, fence_material)
	_add_fence_line(Vector3(0, 0, extent), extent * 2.0, true, fence_material)
	_add_fence_line(Vector3(-extent, 0, 0), extent * 2.0, false, fence_material)
	_add_fence_line(Vector3(extent, 0, 0), extent * 2.0, false, fence_material)

func _add_fence_line(center: Vector3, length: float, along_x: bool, material: Material) -> void:
	var rail_length := length
	var rail_dims := Vector3(rail_length, 0.12, 0.12) if along_x else Vector3(0.12, 0.12, rail_length)
	for height in [0.65, 1.25, 1.85]:
		var rail_body := StaticBody3D.new()
		rail_body.position = center + Vector3(0, height, 0)
		_generated_world.add_child(rail_body)
		var rail_mesh := MeshInstance3D.new()
		var rail_box := BoxMesh.new()
		rail_box.size = rail_dims
		rail_mesh.mesh = rail_box
		rail_mesh.material_override = material
		rail_body.add_child(rail_mesh)
		var rail_collision := CollisionShape3D.new()
		var rail_shape := BoxShape3D.new()
		rail_shape.size = rail_dims
		rail_collision.shape = rail_shape
		rail_body.add_child(rail_collision)

	var post_count: int = int(length / 12.0)
	for i in range(post_count + 1):
		var offset: float = -length * 0.5 + float(i) * 12.0
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.16, 2.0, 0.16)
		post.mesh = post_mesh
		post.material_override = material
		post.position = center + (Vector3(offset, 1.0, 0) if along_x else Vector3(0, 1.0, offset))
		_generated_world.add_child(post)


func _create_traffic_npcs() -> void:
	# A few lightweight traffic cars move along the main road.
	var colors: Array[Color] = [Color(0.08, 0.30, 0.78), Color(0.82, 0.78, 0.62), Color(0.12, 0.48, 0.22)]
	for i in range(3):
		var npc_car := Node3D.new()
		npc_car.name = "TrafficCar_%02d" % i
		npc_car.position = Vector3(-7.0 if i % 2 == 0 else 7.0, 0.0, -150.0 + float(i) * 115.0)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colors[i]
		paint.metallic = 0.38
		paint.roughness = 0.28
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(2.0, 0.62, 4.0)
		body.mesh = body_mesh
		body.position.y = 0.72
		body.material_override = paint
		npc_car.add_child(body)
		var cabin := MeshInstance3D.new()
		var cabin_mesh := BoxMesh.new()
		cabin_mesh.size = Vector3(1.45, 0.62, 1.8)
		cabin.mesh = cabin_mesh
		cabin.position = Vector3(0, 1.30, -0.10)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.035, 0.075, 0.10)
		glass.metallic = 0.3
		glass.roughness = 0.16
		cabin.material_override = glass
		npc_car.add_child(cabin)
		# Quatro rodas visíveis, com pneus e calotas leves para os carros do trânsito.
		var npc_wheels: Array[Node3D] = []
		var tire_material := StandardMaterial3D.new()
		tire_material.albedo_color = Color(0.018, 0.018, 0.022)
		tire_material.roughness = 0.96
		var rim_material := StandardMaterial3D.new()
		rim_material.albedo_color = Color(0.58, 0.62, 0.68)
		rim_material.metallic = 0.88
		rim_material.roughness = 0.22
		for wheel_x in [-0.92, 0.92]:
			for wheel_z in [-1.28, 1.28]:
				var wheel_pivot := Node3D.new()
				wheel_pivot.position = Vector3(wheel_x, 0.43, wheel_z)
				npc_car.add_child(wheel_pivot)
				var tire := MeshInstance3D.new()
				var tire_mesh := CylinderMesh.new()
				tire_mesh.top_radius = 0.39
				tire_mesh.bottom_radius = 0.39
				tire_mesh.height = 0.22
				tire.mesh = tire_mesh
				tire.rotation_degrees.z = 90.0
				tire.material_override = tire_material
				wheel_pivot.add_child(tire)
				var rim := MeshInstance3D.new()
				var rim_mesh := CylinderMesh.new()
				rim_mesh.top_radius = 0.22
				rim_mesh.bottom_radius = 0.22
				rim_mesh.height = 0.235
				rim.mesh = rim_mesh
				rim.rotation_degrees.z = 90.0
				rim.material_override = rim_material
				wheel_pivot.add_child(rim)
				npc_wheels.append(wheel_pivot)
		_generated_world.add_child(npc_car)
		_traffic_npcs.append(npc_car)
		_traffic_wheels.append(npc_wheels)
		_traffic_speeds.append(12.0 + float(i) * 2.0 if i % 2 == 0 else -10.0 - float(i))

func _update_traffic_npcs(delta: float) -> void:
	for i in range(_traffic_npcs.size()):
		var traffic_car: Node3D = _traffic_npcs[i]
		traffic_car.position.z += _traffic_speeds[i] * delta
		for wheel in _traffic_wheels[i]:
			wheel.rotate_x(delta * _traffic_speeds[i] / 0.39)
		if traffic_car.position.z > 215.0:
			traffic_car.position.z = -215.0
		elif traffic_car.position.z < -215.0:
			traffic_car.position.z = 215.0

func _create_walking_npcs() -> void:
	for i in range(npc_count):
		var npc := Node3D.new()
		npc.name = "Pedestrian_%02d" % i
		var side: float = -1.0 if i % 2 == 0 else 1.0
		npc.position = Vector3(side * 19.5, 0.0, -140.0 + float(i) * 28.0)
		var body := MeshInstance3D.new()
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = 0.28
		body_mesh.height = 1.15
		body.mesh = body_mesh
		body.position.y = 0.72
		var body_mat := StandardMaterial3D.new()
		body_mat.albedo_color = [Color(0.12, 0.35, 0.78), Color(0.78, 0.24, 0.12), Color(0.15, 0.55, 0.32)][i % 3]
		body.material_override = body_mat
		npc.add_child(body)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.22
		head_mesh.height = 0.44
		head.mesh = head_mesh
		head.position.y = 1.48
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.72, 0.53, 0.39)
		head.material_override = skin
		npc.add_child(head)
		var dialogue := Label3D.new()
		dialogue.name = "NpcDialogue"
		dialogue.position = Vector3(0, 2.15, 0)
		dialogue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		dialogue.font_size = 32
		dialogue.outline_size = 8
		dialogue.modulate = Color(0.92, 0.98, 1.0, 0.96)
		dialogue.pixel_size = 0.006
		dialogue.text = Localization.get_npc_line(i)
		npc.add_child(dialogue)
		_npc_dialogue_labels.append(dialogue)
		_generated_world.add_child(npc)
		_npcs.append(npc)
		_npc_directions.append(1.0 if i % 2 == 0 else -1.0)

func _update_npcs(delta: float) -> void:
	for i in range(_npcs.size()):
		var npc: Node3D = _npcs[i]
		npc.position.z += _npc_directions[i] * delta * 1.35
		if npc.position.z > 170.0:
			npc.position.z = -170.0
		elif npc.position.z < -170.0:
			npc.position.z = 170.0

func _add_road_segment(at: Vector3, dimensions: Vector3) -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	road.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.105, 0.11, 0.12)
	material.roughness = 0.92
	road.material_override = material
	road.position = at
	_generated_world.add_child(road)

func _add_road_markings() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.88, 0.89, 0.84)
	white.roughness = 0.72
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.95, 0.72, 0.12)
	yellow.roughness = 0.72
	# Faixas contínuas nas bordas e linha central tracejada na avenida principal.
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.16, 0.035, 420.0)
		edge.mesh = edge_mesh
		edge.position = Vector3(side * 14.7, 0.105, 0)
		edge.material_override = white
		_generated_world.add_child(edge)
	for z in range(-200, 205, 18):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.20, 0.035, 8.0)
		stripe.mesh = stripe_mesh
		stripe.position = Vector3(0, 0.108, float(z))
		stripe.material_override = yellow
		_generated_world.add_child(stripe)
	# Marcação simples nas entradas laterais para facilitar a leitura da pista.
	for x in range(-100, 105, 18):
		var cross_mark := MeshInstance3D.new()
		var cross_mesh := BoxMesh.new()
		cross_mesh.size = Vector3(8.0, 0.03, 0.14)
		cross_mark.mesh = cross_mesh
		cross_mark.position = Vector3(float(x), 0.108, -205.0)
		cross_mark.material_override = white
		_generated_world.add_child(cross_mark)

func _add_tree(x: float, z: float) -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.24, 0.13, 0.07)
	trunk_mat.roughness = 1.0
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.30
	trunk_mesh.height = 2.35
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(x, 1.18, z)
	trunk.material_override = trunk_mat
	_generated_world.add_child(trunk)
	# Copa em três volumes sobrepostos: aparência mais natural sem texturas pesadas.
	var foliage_colors: Array[Color] = [Color(0.075, 0.25, 0.09), Color(0.10, 0.33, 0.12), Color(0.15, 0.38, 0.14)]
	var foliage_positions: Array[Vector3] = [Vector3(x, 2.65, z), Vector3(x - 0.72, 2.85, z + 0.12), Vector3(x + 0.68, 2.78, z - 0.10)]
	for i in range(3):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.25 if i == 0 else 0.88
		crown_mesh.height = 2.35 if i == 0 else 1.75
		crown.mesh = crown_mesh
		crown.position = foliage_positions[i]
		var crown_mat := StandardMaterial3D.new()
		crown_mat.albedo_color = foliage_colors[i]
		crown_mat.roughness = 1.0
		crown.material_override = crown_mat
		_generated_world.add_child(crown)


func _add_field_vegetation(extent: float) -> void:
	# Vegetação em MultiMesh: muitos detalhes com poucas chamadas de desenho.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220

	var grass_mesh := SphereMesh.new()
	grass_mesh.radius = 0.5
	grass_mesh.height = 1.0
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.22, 0.43, 0.16)
	grass_material.roughness = 1.0
	grass_mesh.material = grass_material
	var grass_multi := MultiMesh.new()
	grass_multi.transform_format = MultiMesh.TRANSFORM_3D
	grass_multi.mesh = grass_mesh
	var grass_limit: int = [700, 320, 120][optimization_mode]
	grass_multi.instance_count = grass_limit
	var grass_node := MultiMeshInstance3D.new()
	grass_node.name = "GrassDetails"
	grass_node.multimesh = grass_multi
	_generated_world.add_child(grass_node)

	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.75
	bush_mesh.height = 1.25
	var bush_material := StandardMaterial3D.new()
	bush_material.albedo_color = Color(0.12, 0.31, 0.10)
	bush_material.roughness = 1.0
	bush_mesh.material = bush_material
	var bush_multi := MultiMesh.new()
	bush_multi.transform_format = MultiMesh.TRANSFORM_3D
	bush_multi.mesh = bush_mesh
	var bush_limit: int = [110, 45, 16][optimization_mode]
	bush_multi.instance_count = bush_limit
	var bush_node := MultiMeshInstance3D.new()
	bush_node.name = "Bushes"
	bush_node.multimesh = bush_multi
	_generated_world.add_child(bush_node)

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.55
	rock_mesh.height = 0.8
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.38, 0.39, 0.36)
	rock_material.roughness = 1.0
	rock_mesh.material = rock_material
	var rock_multi := MultiMesh.new()
	rock_multi.transform_format = MultiMesh.TRANSFORM_3D
	rock_multi.mesh = rock_mesh
	var rock_limit: int = [60, 24, 8][optimization_mode]
	rock_multi.instance_count = rock_limit
	var rock_node := MultiMeshInstance3D.new()
	rock_node.name = "RoadsideRocks"
	rock_node.multimesh = rock_multi
	_generated_world.add_child(rock_node)

	var grass_index := 0
	var bush_index := 0
	var rock_index := 0
	var attempts := 0
	while (grass_index < grass_limit or bush_index < bush_limit or rock_index < rock_limit) and attempts < 6000:
		attempts += 1
		var x := rng.randf_range(-extent + 12.0, extent - 12.0)
		var z := rng.randf_range(-extent + 12.0, extent - 12.0)
		# Mantém a vegetação fora das pistas e dos acessos laterais.
		var on_main_road := absf(x) < 20.0 and absf(z) < 220.0
		var on_cross_road := absf(z + 205.0) < 15.0 and absf(x) < 125.0
		var on_branch := (absf(x - 108.0) < 15.0 or absf(x + 108.0) < 15.0) and z < -185.0 and z > -extent + 8.0
		if on_main_road or on_cross_road or on_branch:
			continue
		if grass_index < grass_limit:
			var grass_scale := Vector3(rng.randf_range(0.45, 0.9), rng.randf_range(0.10, 0.20), rng.randf_range(0.45, 0.9))
			grass_multi.set_instance_transform(grass_index, Transform3D(Basis().scaled(grass_scale), Vector3(x, 0.10, z)))
			grass_index += 1
		elif bush_index < bush_limit and rng.randf() < 0.24:
			var bush_scale := Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.65, 1.15), rng.randf_range(0.8, 1.5))
			bush_multi.set_instance_transform(bush_index, Transform3D(Basis().scaled(bush_scale), Vector3(x, 0.45, z)))
			bush_index += 1
		elif rock_index < rock_limit:
			var rock_scale := Vector3(rng.randf_range(0.6, 1.2), rng.randf_range(0.35, 0.7), rng.randf_range(0.55, 1.0))
			rock_multi.set_instance_transform(rock_index, Transform3D(Basis().scaled(rock_scale), Vector3(x, 0.20, z)))
			rock_index += 1

func _refresh_npc_dialogues() -> void:
	for i in range(_npc_dialogue_labels.size()):
		if is_instance_valid(_npc_dialogue_labels[i]):
			_npc_dialogue_labels[i].text = Localization.get_npc_line(i)
