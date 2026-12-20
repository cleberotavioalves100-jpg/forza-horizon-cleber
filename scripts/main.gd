extends Node3D

const CarController = preload("res://scripts/car_controller.gd")
const MobileHud = preload("res://scripts/mobile_hud.gd")

func _ready() -> void:
	_setup_input()
	_build_world()
	var car = CarController.new()
	car.name = "PlayerCar"
	add_child(car)
	car.position = Vector3(0, 1.1, 12)
	var hud = CanvasLayer.new()
	hud.name = "MobileHUD"
	add_child(hud)
	var mobile_hud = MobileHud.new()
	hud.add_child(mobile_hud)
	mobile_hud.set_car(car)

func _setup_input() -> void:
	_add_key_action("accelerate", [KEY_W, KEY_UP])
	_add_key_action("brake", [KEY_S, KEY_DOWN])
	_add_key_action("steer_left", [KEY_A, KEY_LEFT])
	_add_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_key_action("handbrake", [KEY_SPACE])
	_add_key_action("car_1", [KEY_1])
	_add_key_action("car_2", [KEY_2])
	_add_key_action("car_3", [KEY_3])

func _process(_delta: float) -> void:
	var car = get_node_or_null("PlayerCar")
	if car == null:
		return
	if Input.is_action_just_pressed("car_1"):
		car.set_car_style(0)
	elif Input.is_action_just_pressed("car_2"):
		car.set_car_style(1)
	elif Input.is_action_just_pressed("car_3"):
		car.set_car_style(2)

func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func _build_world() -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	add_child(ground_body)
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(500, 500)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.24, 0.42, 0.22)
	ground_mesh.material_override = ground_material
	ground_body.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(500, 0.2, 500)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground_body.add_child(ground_collision)

	_add_road_segment(Vector3(0, 0.02, 0), Vector3(18, 0.12, 260))
	_add_road_segment(Vector3(0, 0.025, -125), Vector3(150, 0.12, 16))
	_add_road_segment(Vector3(70, 0.025, -125), Vector3(16, 0.12, 150))
	_add_road_segment(Vector3(-70, 0.025, -125), Vector3(16, 0.12, 150))

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	add_child(sun)

	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	environment.ambient_light_energy = 0.55
	world_env.environment = environment
	add_child(world_env)

func _add_road_segment(at: Vector3, dimensions: Vector3) -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	road.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.13, 0.15)
	road.material_override = material
	road.position = at
	add_child(road)
