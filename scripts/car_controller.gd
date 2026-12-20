extends CharacterBody3D

@export var acceleration: float = 22.0
@export var reverse_acceleration: float = 11.0
@export var max_speed: float = 42.0
@export var reverse_speed: float = 12.0
@export var steering_speed: float = 1.65
@export var drag: float = 8.0

var speed: float = 0.0
var camera: Camera3D
var speed_label_value: float = 0.0
var _visual_root: Node3D
var _mouse_steer: float = 0.0
var selected_car: int = 0

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.35
	_build_car()
	_build_camera()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not DisplayServer.is_touchscreen_available():
		var mouse_event := event as InputEventMouseMotion
		_mouse_steer = clampf(_mouse_steer + mouse_event.relative.x * 0.018, -1.0, 1.0)

func _physics_process(delta: float) -> void:
	var throttle: float = Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
	var keyboard_steering: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var steering: float = clampf(keyboard_steering + _mouse_steer, -1.0, 1.0)
	var handbrake: bool = Input.is_action_pressed("handbrake")
	_mouse_steer = move_toward(_mouse_steer, 0.0, 2.8 * delta)

	if throttle > 0.0:
		speed = move_toward(speed, max_speed, acceleration * throttle * delta)
	elif throttle < 0.0:
		if speed > 1.0:
			speed = move_toward(speed, 0.0, reverse_acceleration * delta * 2.0)
		else:
			speed = move_toward(speed, -reverse_speed, reverse_acceleration * abs(throttle) * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta * (2.0 if handbrake else 1.0))

	if handbrake:
		speed = move_toward(speed, 0.0, 24.0 * delta)

	var steering_factor: float = clampf(abs(speed) / 8.0, 0.15, 1.0)
	if abs(speed) > 0.25:
		rotate_y(-steering * steering_speed * steering_factor * delta * sign(speed))

	var forward: Vector3 = -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	speed_label_value = abs(speed) * 3.6
	_update_camera(delta)

func set_car_style(style_index: int) -> void:
	selected_car = clampi(style_index, 0, 2)
	match selected_car:
		0:
			max_speed = 48.0
			acceleration = 24.0
			steering_speed = 1.75
		1:
			max_speed = 36.0
			acceleration = 19.0
			steering_speed = 1.45
		2:
			max_speed = 43.0
			acceleration = 22.0
			steering_speed = 1.95
	if is_inside_tree() and _visual_root != null:
		_build_car_visuals()

func _build_car() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "CarVisuals"
	add_child(_visual_root)
	_build_car_visuals()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.0, 3.5)
	collision.shape = shape
	collision.position.y = 0.62
	add_child(collision)

func _build_car_visuals() -> void:
	for child in _visual_root.get_children():
		child.queue_free()
	var body_size := Vector3(1.9, 0.58, 3.8)
	var cabin_size := Vector3(1.45, 0.62, 1.75)
	var body_color := Color(0.82, 0.12, 0.08)
	var wheel_radius: float = 0.42
	match selected_car:
		1:
			body_size = Vector3(2.0, 0.82, 3.65)
			cabin_size = Vector3(1.55, 0.82, 1.85)
			body_color = Color(0.10, 0.36, 0.78)
			wheel_radius = 0.48
		2:
			body_size = Vector3(1.85, 0.52, 3.7)
			cabin_size = Vector3(1.42, 0.65, 1.7)
			body_color = Color(0.92, 0.62, 0.08)
			wheel_radius = 0.40

	var body_mesh := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = body_size
	body_mesh.mesh = body
	body_mesh.position.y = 0.62
	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.3
	paint.roughness = 0.3
	body_mesh.material_override = paint
	_visual_root.add_child(body_mesh)

	var cabin_mesh := MeshInstance3D.new()
	var cabin := BoxMesh.new()
	cabin.size = cabin_size
	cabin_mesh.mesh = cabin
	cabin_mesh.position = Vector3(0, 1.15 if selected_car != 1 else 1.35, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.19, 0.25)
	glass.metallic = 0.25
	cabin_mesh.material_override = glass
	_visual_root.add_child(cabin_mesh)

	for x in [-0.98, 0.98]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = wheel_radius
			cylinder.bottom_radius = wheel_radius
			cylinder.height = 0.30
			wheel.mesh = cylinder
			wheel.position = Vector3(x, wheel_radius, z)
			wheel.rotation_degrees.z = 90
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.035, 0.035, 0.04)
			wheel.material_override = rubber
			_visual_root.add_child(wheel)

	# Small front lights add detail without expensive textures.
	for x in [-0.62, 0.62]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.32, 0.12, 0.045)
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(x, 0.72, -1.92)
		var lamp_material := StandardMaterial3D.new()
		lamp_material.albedo_color = Color(1.0, 0.92, 0.65)
		lamp_material.emission_enabled = true
		lamp_material.emission = Color(0.8, 0.7, 0.4)
		lamp.material_override = lamp_material
		_visual_root.add_child(lamp)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.position = Vector3(0, 4.2, 8.5)
	camera.rotation_degrees = Vector3(-13, 180, 0)
	camera.current = true
	add_child(camera)

func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var desired: Vector3 = global_position + global_transform.basis * Vector3(0, 4.2, 8.5)
	camera.global_position = camera.global_position.lerp(desired, clampf(delta * 5.0, 0.0, 1.0))
	camera.look_at(global_position + Vector3(0, 1.0, 0), Vector3.UP)
