extends Node3D

const CarController = preload("res://scripts/car_controller.gd")
const MobileHud = preload("res://scripts/mobile_hud.gd")

func _ready() -> void:
	_setup_input()
	_build_world()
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
	plane.size = Vector2(650, 650)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.20, 0.38, 0.18)
	ground_material.roughness = 1.0
	ground_mesh.material_override = ground_material
	ground_body.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(650, 0.2, 650)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground_body.add_child(ground_collision)

	# Wider main road and connected side roads.
	_add_road_segment(Vector3(0, 0.02, 0), Vector3(32, 0.12, 420))
	_add_road_segment(Vector3(0, 0.025, -205), Vector3(230, 0.12, 24))
	_add_road_segment(Vector3(108, 0.025, -205), Vector3(24, 0.12, 180))
	_add_road_segment(Vector3(-108, 0.025, -205), Vector3(24, 0.12, 180))
	_add_road_markings()

	# Low-cost scenery: repeated primitive trees and distant hills.
	for z in range(-280, 181, 28):
		_add_tree(-24.0, float(z))
		_add_tree(24.0, float(z))
	for x in range(-180, 181, 45):
		_add_tree(float(x), -225.0)
		_add_tree(float(x), 18.0)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 100.0
	add_child(sun)

	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	environment.ambient_light_energy = 0.65
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	world_env.environment = environment
	add_child(world_env)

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
	add_child(road)

func _add_road_markings() -> void:
	for z in range(-200, 205, 18):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.22, 0.025, 8.0)
		stripe.mesh = stripe_mesh
		stripe.position = Vector3(0, 0.095, float(z))
		var stripe_material := StandardMaterial3D.new()
		stripe_material.albedo_color = Color(0.92, 0.88, 0.68)
		stripe.material_override = stripe_material
		add_child(stripe)

func _add_tree(x: float, z: float) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(x, 1.1, z)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.24, 0.13, 0.07)
	trunk.material_override = trunk_mat
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.35
	crown_mesh.height = 2.5
	crown.mesh = crown_mesh
	crown.position = Vector3(x, 2.9, z)
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color(0.10, 0.30, 0.12)
	crown_mat.roughness = 1.0
	crown.material_override = crown_mat
	add_child(crown)
