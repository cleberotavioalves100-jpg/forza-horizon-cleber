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
var selected_car: int = 0
var _engine_player: AudioStreamPlayer
var _engine_playback: AudioStreamGeneratorPlayback
var _engine_phase: float = 0.0
var _engine_time: float = 0.0

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.35
	_build_car()
	_build_camera()
	_build_engine_audio()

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

func _process(delta: float) -> void:
	_update_engine_audio(delta)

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

	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.48
	paint.roughness = 0.22
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.8

	var body_mesh := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = body_size
	body_mesh.mesh = body
	body_mesh.position.y = 0.62
	body_mesh.material_override = paint
	_visual_root.add_child(body_mesh)

	var cabin_mesh := MeshInstance3D.new()
	var cabin := BoxMesh.new()
	cabin.size = cabin_size
	cabin_mesh.mesh = cabin
	cabin_mesh.position = Vector3(0, 1.15 if selected_car != 1 else 1.35, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.09, 0.13)
	glass.metallic = 0.35
	glass.roughness = 0.12
	cabin_mesh.material_override = glass
	_visual_root.add_child(cabin_mesh)

	# Front and rear bumpers, grille, mirrors and lights.
	_add_box(Vector3(1.72, 0.18, 0.18), Vector3(0, 0.38, -1.94), Color(0.08, 0.08, 0.09))
	_add_box(Vector3(1.72, 0.18, 0.18), Vector3(0, 0.38, 1.94), Color(0.08, 0.08, 0.09))
	_add_box(Vector3(0.72, 0.18, 0.035), Vector3(0, 0.53, -2.035), Color(0.025, 0.025, 0.03))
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
			rubber.albedo_color = Color(0.025, 0.025, 0.03)
			rubber.roughness = 0.95
			wheel.material_override = rubber
			_visual_root.add_child(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = wheel_radius * 0.48
			hub_mesh.bottom_radius = wheel_radius * 0.48
			hub_mesh.height = 0.315
			hub.mesh = hub_mesh
			hub.position = Vector3(x * 1.01, wheel_radius, z)
			hub.rotation_degrees.z = 90
			var hub_mat := StandardMaterial3D.new()
			hub_mat.albedo_color = Color(0.55, 0.58, 0.62)
			hub_mat.metallic = 0.85
			hub_mat.roughness = 0.2
			hub.material_override = hub_mat
			_visual_root.add_child(hub)

	for x in [-0.62, 0.62]:
		_add_box(Vector3(0.32, 0.12, 0.045), Vector3(x, 0.72, -1.94), Color(1.0, 0.93, 0.72), true)
		_add_box(Vector3(0.28, 0.12, 0.045), Vector3(x, 0.68, 1.94), Color(0.8, 0.025, 0.02), true)

func _add_box(dimensions: Vector3, at: Vector3, color: Color, emissive: bool = false) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.28
	if emissive:
		material.emission_enabled = true
		material.emission = color * 0.35
	mesh_instance.material_override = material
	_visual_root.add_child(mesh_instance)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ForzaChaseCamera"
	camera.position = Vector3(0, 4.8, 9.5)
	camera.fov = 76.0
	camera.current = true
	add_child(camera)

func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var desired: Vector3 = global_position + global_transform.basis * Vector3(0, 4.8, 9.5)
	camera.global_position = camera.global_position.lerp(desired, clampf(delta * 4.5, 0.0, 1.0))
	camera.look_at(global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _build_engine_audio() -> void:
	_engine_player = AudioStreamPlayer.new()
	_engine_player.name = "EngineSound"
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.18
	_engine_player.stream = generator
	_engine_player.volume_db = -12.0
	add_child(_engine_player)
	_engine_player.play()
	_engine_playback = _engine_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_engine_audio(delta: float) -> void:
	if _engine_playback == null:
		return
	_engine_time += delta
	var frames: int = _engine_playback.get_frames_available()
	var rpm_factor: float = clampf(abs(speed) / maxf(max_speed, 1.0), 0.0, 1.0)
	var frequency: float = 48.0 + rpm_factor * 105.0
	var amplitude: float = 0.035 + rpm_factor * 0.10
	for i in range(frames):
		var wave: float = sin(_engine_phase) * 0.72 + sin(_engine_phase * 2.03) * 0.20 + sin(_engine_phase * 0.5) * 0.08
		var sample: float = wave * amplitude
		_engine_playback.push_frame(Vector2(sample, sample))
		_engine_phase = fmod(_engine_phase + TAU * frequency / 22050.0, TAU)
