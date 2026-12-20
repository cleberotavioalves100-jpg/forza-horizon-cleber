extends CharacterBody3D

@export var acceleration := 22.0
@export var reverse_acceleration := 11.0
@export var max_speed := 42.0
@export var reverse_speed := 12.0
@export var steering_speed := 1.65
@export var drag := 8.0

var speed := 0.0
var camera: Camera3D
var speed_label_value := 0.0
var _visual_root: Node3D

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.35
	_build_car()
	_build_camera()

func _physics_process(delta: float) -> void:
	var throttle: float = Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
	var steering: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var handbrake: bool = Input.is_action_pressed("handbrake")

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

func _build_car() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	var body_mesh := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(1.9, 0.58, 3.8)
	body_mesh.mesh = body
	body_mesh.position.y = 0.62
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.82, 0.12, 0.08)
	paint.metallic = 0.35
	paint.roughness = 0.32
	body_mesh.material_override = paint
	_visual_root.add_child(body_mesh)

	var cabin_mesh := MeshInstance3D.new()
	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.45, 0.62, 1.75)
	cabin_mesh.mesh = cabin
	cabin_mesh.position = Vector3(0, 1.15, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.22, 0.29)
	glass.metallic = 0.2
	cabin_mesh.material_override = glass
	_visual_root.add_child(cabin_mesh)

	for x in [-0.98, 0.98]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.42
			cylinder.bottom_radius = 0.42
			cylinder.height = 0.28
			wheel.mesh = cylinder
			wheel.position = Vector3(x, 0.42, z)
			wheel.rotation_degrees.z = 90
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.035, 0.035, 0.04)
			wheel.material_override = rubber
			_visual_root.add_child(wheel)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.0, 3.5)
	collision.shape = shape
	collision.position.y = 0.62
	add_child(collision)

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
