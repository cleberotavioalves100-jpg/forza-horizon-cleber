extends CharacterBody3D

@export var acceleration: float = 28.0
@export var reverse_acceleration: float = 11.0
@export var max_speed: float = 66.7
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
var _horn_player: AudioStreamPlayer
var _horn_playback: AudioStreamGeneratorPlayback
var _horn_phase_a: float = 0.0
var _horn_phase_b: float = 0.0
var _horn_envelope: float = 0.0
var _engine_phase: float = 0.0
var _engine_secondary_phase: float = 0.0
var _engine_time: float = 0.0
var _engine_start_timer: float = 1.35
var _engine_start_envelope: float = 0.0
var _audio_last_gear: int = 1
var _shift_audio_envelope: float = 0.0
var _reverse_camera_yaw: float = 0.0
var _on_foot: bool = false
var _parked_vehicle_transform: Transform3D
var _parked_vehicle_visual: Node3D
var _driver_avatar: Node3D
var _rumble_timer: float = 0.0
var _limiter_rumble_timer: float = 0.0
var _limiter_phase: float = 0.0
var _rev_limiter_active: bool = false
var camera_distance_mode: int = 1
var camera_yaw: float = 0.0
var camera_pitch: float = 0.12
var _camera_yaw_target: float = 0.0
var _camera_pitch_target: float = 0.12
var camera_view_mode: int = 0
var camera_control_locked: bool = false
var _last_dpad_left_ms: int = -1000
var _camera_curve_yaw: float = 0.0
var _mouse_camera_active: bool = false
var _camera_toggle_joy_action: String = "toggle_camera_view"
var _camera_lock_key_action: String = "toggle_camera_lock"
var current_gear: int = 1
var manual_transmission: bool = false
var engine_rpm_value: int = 850
var _wheel_pivots: Array[Node3D] = []
var _wheel_roll_nodes: Array[Node3D] = []
var _wheel_roll: float = 0.0
var _steering_wheel: Node3D
var _footstep_player: AudioStreamPlayer
var _footstep_timer: float = 0.0
var _footstep_rng := RandomNumberGenerator.new()

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.35
	_build_car()
	_setup_gamepad_controls()
	_build_camera()
	_build_engine_audio()
	_build_horn_audio()
	_build_footstep_audio()
	_footstep_rng.randomize()

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("enter_exit_vehicle"):
		_toggle_vehicle_mode()
	if _on_foot:
		_update_on_foot(delta)
		return
	var accelerate_input: float = Input.get_action_strength("accelerate")
	var brake_input: float = Input.get_action_strength("brake")
	var steering: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var handbrake: bool = Input.is_action_pressed("handbrake")

	if manual_transmission:
		# No manual, descer da primeira marcha seleciona R; subir de R volta para M1.
		if Input.is_action_just_pressed("shift_up"):
			current_gear = 1 if current_gear < 1 else mini(current_gear + 1, 6)
		if Input.is_action_just_pressed("shift_down"):
			current_gear = -1 if current_gear == 1 else maxi(current_gear - 1, 1)
	else:
		current_gear = 1 if speed >= -0.5 else -1

	var gear_limits: Array[float] = [0.0, 0.20, 0.36, 0.53, 0.70, 0.86, 1.0]
	var forward_limit: float = max_speed * (gear_limits[clampi(current_gear, 1, 6)] if manual_transmission else 1.0)
	if manual_transmission:
		if current_gear == -1:
			if accelerate_input > 0.0:
				speed = move_toward(speed, -reverse_speed, reverse_acceleration * accelerate_input * delta)
			elif brake_input > 0.0:
				speed = move_toward(speed, 0.0, reverse_acceleration * brake_input * 2.0 * delta)
		else:
			if accelerate_input > 0.0:
				speed = move_toward(speed, forward_limit, acceleration * accelerate_input * delta)
			elif brake_input > 0.0:
				speed = move_toward(speed, 0.0, reverse_acceleration * brake_input * 2.0 * delta)
			else:
				speed = move_toward(speed, 0.0, drag * delta)
	else:
		if accelerate_input > 0.0:
			speed = move_toward(speed, forward_limit, acceleration * accelerate_input * delta)
		elif brake_input > 0.0:
			if speed > 1.0:
				speed = move_toward(speed, 0.0, reverse_acceleration * brake_input * 2.0 * delta)
			else:
				speed = move_toward(speed, -reverse_speed, reverse_acceleration * brake_input * delta)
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
	_update_gear_and_wheels(delta, steering)
	_update_camera(delta)
	_update_controller_rumble(delta)

func _process(delta: float) -> void:
	_update_engine_audio(delta)
	_update_horn_audio(delta)
	_update_camera_input(delta)

func set_car_style(style_index: int) -> void:
	selected_car = clampi(style_index, 0, 29)
	var top_speeds: Array[float] = [66.7,57.6,34.4,52.8,46.4,60.8,41.6,70.4,38.4,63.2,71.2,68.8,69.5,72.0,74.0,63.0,58.0,76.0,67.0,62.0,55.0,52.0,64.0,70.0,73.0,78.0,80.0,82.0,75.0,84.0]
	var accelerations: Array[float] = [28.0,23.2,17.6,21.6,19.2,24.8,18.4,30.4,16.0,26.4,31.2,27.2,29.0,32.0,34.0,24.0,22.0,35.0,27.0,25.0,21.0,19.0,26.0,31.0,33.0,37.0,39.0,40.0,34.0,42.0]
	var steering_values: Array[float] = [1.75,1.65,1.95,1.58,1.72,1.82,1.48,1.90,1.62,1.78,1.88,1.48,1.82,1.86,1.92,1.58,1.64,1.95,1.72,1.68,1.52,1.48,1.66,1.84,1.90,1.94,1.96,1.92,1.88,1.98]
	max_speed = top_speeds[selected_car]
	acceleration = accelerations[selected_car]
	steering_speed = steering_values[selected_car]
	if is_inside_tree() and _visual_root != null:
		_build_car_visuals()

func _build_car() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "CarVisuals"
	add_child(_visual_root)
	_build_car_visuals()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.08, 3.9)
	collision.shape = shape
	collision.position.y = 0.62
	add_child(collision)

func _build_car_visuals() -> void:
	for child in _visual_root.get_children():
		child.queue_free()
	_wheel_pivots.clear()
	_wheel_roll_nodes.clear()

	# Modelo 3D externo opcional do Supra MK4. Se o GLB ainda não existir,
	# o carro procedural atual continua funcionando normalmente.
	if selected_car == 10:
		var supra_model_path := "res://assets/cars/supra_mk4.glb"
		if ResourceLoader.exists(supra_model_path):
			var supra_scene := load(supra_model_path) as PackedScene
			if supra_scene != null:
				var supra_model := supra_scene.instantiate()
				supra_model.name = "SupraMK4_ExternalModel"
				_visual_root.add_child(supra_model)
				return

	var body_size := Vector3(1.9, 0.58, 3.8)
	var cabin_size := Vector3(1.42, 0.66, 1.72)
	var body_colors: Array[Color] = [
		Color(0.82, 0.12, 0.08), Color(0.10, 0.36, 0.78), Color(0.92, 0.62, 0.08),
		Color(0.12, 0.58, 0.34), Color(0.62, 0.16, 0.72), Color(0.88, 0.88, 0.90),
		Color(0.12, 0.14, 0.18), Color(0.04, 0.62, 0.72), Color(0.72, 0.32, 0.10),
		Color(0.78, 0.08, 0.28), Color(1.0, 0.24, 0.025), Color(0.035, 0.035, 0.04),
		Color(0.08,0.16,0.42), Color(0.68,0.08,0.06), Color(0.12,0.12,0.14), Color(0.82,0.82,0.78),
		Color(0.06,0.28,0.18), Color(0.32,0.36,0.42), Color(0.72,0.12,0.08), Color(0.05,0.06,0.08),
		Color(0.92,0.76,0.12), Color(0.16,0.34,0.52), Color(0.58,0.58,0.62), Color(0.42,0.08,0.12),
		Color(0.10,0.10,0.12), Color(0.78,0.78,0.80), Color(0.12,0.32,0.22), Color(0.52,0.18,0.06)
	]
	var body_color: Color = body_colors[selected_car]
	var wheel_radius: float = 0.42
	match selected_car:
		1:
			body_size = Vector3(2.0, 0.78, 3.65)
			cabin_size = Vector3(1.52, 0.78, 1.82)
			wheel_radius = 0.48
		2:
			body_size = Vector3(1.85, 0.52, 3.7)
			cabin_size = Vector3(1.40, 0.62, 1.66)
			wheel_radius = 0.40
		3, 5, 7, 9:
			body_size = Vector3(1.92, 0.54, 4.05)
			cabin_size = Vector3(1.38, 0.60, 1.62)
			wheel_radius = 0.44
		4, 6, 8, 15, 16, 18, 19, 20, 21, 22:
			body_size = Vector3(2.05, 0.72, 3.95)
			cabin_size = Vector3(1.55, 0.74, 1.88)
			wheel_radius = 0.50
		13, 14, 17, 23, 24, 25, 26, 27, 28, 29:
			body_size = Vector3(1.96, 0.54, 4.12)
			cabin_size = Vector3(1.43, 0.62, 1.72)
			wheel_radius = 0.43
		10:
			body_size = Vector3(1.98, 0.58, 4.10)
			cabin_size = Vector3(1.45, 0.66, 1.78)
			wheel_radius = 0.44
		11:
			body_size = Vector3(2.08, 0.68, 4.25)
			cabin_size = Vector3(1.58, 0.72, 1.92)
			wheel_radius = 0.50

	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.55
	paint.roughness = 0.2
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.9

	# Rounded lower body, hood and rear deck make the silhouette less boxy.
	_add_ellipsoid(Vector3(0, 0.66, 0), Vector3(0.98, 0.30, 1.92), paint)
	if selected_car != 10:
		_add_ellipsoid(Vector3(0, 0.76, -1.05), Vector3(0.91, 0.22, 0.82), paint)
	else:
		# Capô removido: compartimento do motor exposto no Supra de pista.
		_add_box(Vector3(1.62, 0.12, 1.12), Vector3(0, 0.76, -1.03), Color(0.045, 0.05, 0.055))
	_add_ellipsoid(Vector3(0, 0.75, 1.30), Vector3(0.91, 0.23, 0.62), paint)
	_add_ellipsoid(Vector3(0, 0.59, 1.73), Vector3(0.90, 0.22, 0.30), paint)
	if selected_car == 11:
		# Capô longo e musculoso do cupê clássico.
		_add_ellipsoid(Vector3(0, 0.78, -1.12), Vector3(0.99, 0.24, 0.94), paint)

	var cabin_mat := StandardMaterial3D.new()
	cabin_mat.albedo_color = Color(0.035, 0.085, 0.12)
	cabin_mat.metallic = 0.42
	cabin_mat.roughness = 0.13
	_add_ellipsoid(Vector3(0, 1.17 if selected_car != 1 else 1.34, -0.12), Vector3(cabin_size.x * 0.5, cabin_size.y * 0.55, cabin_size.z * 0.5), cabin_mat)
	_add_box(Vector3(cabin_size.x * 0.76, 0.09, cabin_size.z * 0.72), Vector3(0, 1.48 if selected_car != 1 else 1.72, -0.12), body_color)
	_add_box(Vector3(0.10, 0.08, 1.55), Vector3(0, 1.03, -0.12), Color(0.08, 0.08, 0.09))
	_add_car_glass_and_trim(paint)
	_add_realism_details()
	if selected_car in [3, 5, 7, 9]:
		_add_box(Vector3(1.55, 0.12, 0.24), Vector3(0, 1.20, 1.78), body_color)
	if selected_car in [4, 6, 8]:
		_add_box(Vector3(1.72, 0.18, 0.34), Vector3(0, 0.98, 1.76), Color(0.08, 0.08, 0.09))
	if selected_car == 10:
		_add_supra_twin_turbos()
	if selected_car == 11:
		_add_charger_blower()

	# Front and rear bumpers, grille, mirrors, side skirts and lights.
	_add_box(Vector3(1.72, 0.17, 0.18), Vector3(0, 0.40, -1.94), Color(0.07, 0.07, 0.08))
	_add_box(Vector3(1.78, 0.19, 0.20), Vector3(0, 0.40, 1.96), Color(0.07, 0.07, 0.08))
	_add_box(Vector3(1.52, 0.10, 0.16), Vector3(0, 0.31, 2.02), Color(0.025, 0.03, 0.035))
	# Body kit esportivo compartilhado: para-choques esculpidos, splitter e difusor.
	var fascia := StandardMaterial3D.new()
	fascia.albedo_color = body_color.darkened(0.12)
	fascia.metallic = 0.42
	fascia.roughness = 0.24
	_add_box(Vector3(1.82, 0.13, 0.10), Vector3(0, 0.48, -2.005), fascia)
	_add_box(Vector3(1.92, 0.055, 0.30), Vector3(0, 0.285, -2.045), Color(0.018, 0.021, 0.026))
	_add_box(Vector3(1.78, 0.10, 0.22), Vector3(0, 0.30, 2.00), Color(0.025, 0.029, 0.034))
	for intake_x in [-0.68, 0.68]:
		_add_box(Vector3(0.36, 0.16, 0.035), Vector3(intake_x, 0.53, -2.045), Color(0.012, 0.016, 0.020))
		_add_box(Vector3(0.055, 0.12, 0.045), Vector3(intake_x, 0.53, -2.068), Color(0.30, 0.32, 0.34))
	for fin_x in [-0.60, -0.30, 0.0, 0.30, 0.60]:
		_add_box(Vector3(0.045, 0.12, 0.25), Vector3(fin_x, 0.245, 1.99), Color(0.08, 0.09, 0.10))
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.24, 0.09, 0.34), Vector3(side * 0.91, 0.37, -1.91), Color(0.025, 0.03, 0.035))
		_add_box(Vector3(0.10, 0.10, 1.48), Vector3(side * 0.99, 0.34, 0.0), Color(0.035, 0.04, 0.045))
	if selected_car == 10:
		# Acabamento específico do Supra: splitter, canards e detalhes laranja.
		_add_box(Vector3(1.98, 0.045, 0.34), Vector3(0, 0.25, -2.08), Color(0.012, 0.015, 0.019))
		for side in [-1.0, 1.0]:
			_add_box(Vector3(0.30, 0.045, 0.20), Vector3(side * 0.88, 0.34, -1.98), Color(0.95, 0.20, 0.025))
			_add_box(Vector3(0.07, 0.10, 0.52), Vector3(side * 0.99, 0.56, 1.26), Color(0.95, 0.20, 0.025))
	var exhaust_material := StandardMaterial3D.new()
	exhaust_material.albedo_color = Color(0.58, 0.61, 0.65)
	exhaust_material.metallic = 0.88
	exhaust_material.roughness = 0.22
	for exhaust_x in [-0.62, 0.62]:
		_add_cylinder(Vector3(exhaust_x, 0.43, 2.055), 0.075, 0.20, exhaust_material, Vector3(90, 0, 0))
	_add_box(Vector3(0.72, 0.18, 0.04), Vector3(0, 0.55, -2.035), Color(0.02, 0.02, 0.025))
	for x in [-0.98, 0.98]:
		_add_box(Vector3(0.08, 0.16, 2.25), Vector3(x, 0.43, 0.0), Color(0.10, 0.10, 0.11))
		_add_ellipsoid(Vector3(x * 0.98, 1.10, -0.72), Vector3(0.16, 0.10, 0.22), paint)
		for z in [-1.25, 1.25]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, wheel_radius, z)
			_visual_root.add_child(pivot)
			var rolling_node := Node3D.new()
			pivot.add_child(rolling_node)
			_build_detailed_wheel(rolling_node, wheel_radius, signf(x), z > 0.0)
			_wheel_pivots.append(pivot)
			_wheel_roll_nodes.append(rolling_node)
	_add_widebody_arches(wheel_radius, paint)


	for x in [-0.62, 0.62]:
		_add_box(Vector3(0.32, 0.12, 0.045), Vector3(x, 0.72, -1.94), Color(1.0, 0.94, 0.76), true)
		_add_box(Vector3(0.34, 0.14, 0.055), Vector3(x, 0.70, 1.985), Color(0.8, 0.025, 0.02), true)
		_add_box(Vector3(0.22, 0.035, 0.06), Vector3(x, 0.58, 1.99), Color(1.0, 0.18, 0.025), true)


	_build_steering_wheel()


func _build_steering_wheel() -> void:
	# Volante visível pela câmera de cabine, com geometria leve.
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "SteeringWheel"
	_steering_wheel.position = Vector3(-0.38, 1.22, -0.48)
	_visual_root.add_child(_steering_wheel)

	var wheel_material := StandardMaterial3D.new()
	wheel_material.albedo_color = Color(0.035, 0.038, 0.042)
	wheel_material.metallic = 0.18
	wheel_material.roughness = 0.42
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.155
	ring_mesh.outer_radius = 0.195
	ring.mesh = ring_mesh
	ring.rotation.x = PI * 0.5
	ring.material_override = wheel_material
	_steering_wheel.add_child(ring)

	var spoke_material := StandardMaterial3D.new()
	spoke_material.albedo_color = Color(0.48, 0.50, 0.53)
	spoke_material.metallic = 0.82
	spoke_material.roughness = 0.25
	for spoke_index in range(3):
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.035, 0.17, 0.035)
		spoke.mesh = spoke_mesh
		var angle := TAU * float(spoke_index) / 3.0
		spoke.position = Vector3(sin(angle) * 0.085, cos(angle) * 0.085, 0.0)
		spoke.rotation.z = -angle
		spoke.material_override = spoke_material
		_steering_wheel.add_child(spoke)

	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.055
	hub_mesh.bottom_radius = 0.055
	hub_mesh.height = 0.045
	hub.mesh = hub_mesh
	hub.rotation.x = PI * 0.5
	hub.material_override = spoke_material
	_steering_wheel.add_child(hub)


func _build_detailed_wheel(parent: Node3D, radius: float, outward: float, rear_wheel: bool) -> void:
	# Pneu toroidal, aro côncavo, disco, pinça e dez raios leves.
	var tire_material := StandardMaterial3D.new()
	tire_material.albedo_color = Color(0.018, 0.019, 0.022)
	tire_material.roughness = 0.96
	var tire := MeshInstance3D.new()
	var tire_mesh := TorusMesh.new()
	tire_mesh.inner_radius = radius * 0.70
	tire_mesh.outer_radius = radius
	tire_mesh.rings = 40
	tire_mesh.ring_segments = 12
	tire.mesh = tire_mesh
	tire.rotation_degrees.z = 90
	tire.scale = Vector3(1.0, 1.18 if rear_wheel else 1.0, 1.0)
	tire.material_override = tire_material
	parent.add_child(tire)

	var disc_material := StandardMaterial3D.new()
	disc_material.albedo_color = Color(0.31, 0.34, 0.37)
	disc_material.metallic = 0.88
	disc_material.roughness = 0.34
	var disc := MeshInstance3D.new()
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = radius * 0.70
	disc_mesh.bottom_radius = radius * 0.70
	disc_mesh.height = 0.045
	disc.mesh = disc_mesh
	disc.scale = Vector3(1.0, 1.12 if rear_wheel else 1.0, 1.0)
	disc.position.x = outward * 0.075
	disc.rotation_degrees.z = 90
	disc.material_override = disc_material
	parent.add_child(disc)

	var rim_base_material := StandardMaterial3D.new()
	rim_base_material.albedo_color = Color(0.035, 0.043, 0.052)
	rim_base_material.metallic = 0.78
	rim_base_material.roughness = 0.25
	var rim_base := MeshInstance3D.new()
	var rim_base_mesh := CylinderMesh.new()
	rim_base_mesh.top_radius = radius * 0.31
	rim_base_mesh.bottom_radius = radius * 0.31
	rim_base_mesh.height = 0.13
	rim_base.mesh = rim_base_mesh
	rim_base.scale = Vector3(1.0, 1.12 if rear_wheel else 1.0, 1.0)
	rim_base.position.x = outward * 0.105
	rim_base.rotation_degrees.z = 90
	rim_base.material_override = rim_base_material
	parent.add_child(rim_base)

	var alloy_material := StandardMaterial3D.new()
	alloy_material.albedo_color = Color(0.68, 0.72, 0.77)
	alloy_material.metallic = 0.94
	alloy_material.roughness = 0.19
	var rim_ring := MeshInstance3D.new()
	var rim_ring_mesh := TorusMesh.new()
	rim_ring_mesh.inner_radius = radius * 0.43
	rim_ring_mesh.outer_radius = radius * 0.68
	rim_ring_mesh.rings = 36
	rim_ring_mesh.ring_segments = 10
	rim_ring.mesh = rim_ring_mesh
	rim_ring.position.x = outward * 0.17
	rim_ring.rotation_degrees.z = 90
	rim_ring.scale = Vector3(1.0, 1.12 if rear_wheel else 1.0, 1.0)
	rim_ring.material_override = alloy_material
	parent.add_child(rim_ring)

	var spoke_count := 10 if rear_wheel else 8
	for spoke_index in range(spoke_count):
		var angle := TAU * float(spoke_index) / float(spoke_count)
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.045, radius * 0.62, 0.052)
		spoke.mesh = spoke_mesh
		spoke.position = Vector3(outward * 0.18, cos(angle) * radius * 0.30, sin(angle) * radius * 0.30)
		spoke.rotation.x = angle
		spoke.material_override = alloy_material
		parent.add_child(spoke)

	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = radius * 0.19
	hub_mesh.bottom_radius = radius * 0.19
	hub_mesh.height = 0.18
	hub.mesh = hub_mesh
	hub.position.x = outward * 0.18
	hub.rotation_degrees.z = 90
	hub.material_override = alloy_material
	parent.add_child(hub)

	var bolt_material := StandardMaterial3D.new()
	bolt_material.albedo_color = Color(0.83, 0.85, 0.88)
	bolt_material.metallic = 0.9
	for bolt_index in range(5):
		var angle := TAU * float(bolt_index) / 5.0
		var bolt := MeshInstance3D.new()
		var bolt_mesh := SphereMesh.new()
		bolt_mesh.radius = 0.022
		bolt_mesh.height = 0.044
		bolt.mesh = bolt_mesh
		bolt.scale = Vector3(0.8, 0.8, 0.8)
		bolt.position = Vector3(outward * 0.205, cos(angle) * radius * 0.25, sin(angle) * radius * 0.25)
		bolt.material_override = bolt_material
		parent.add_child(bolt)

	var caliper_material := StandardMaterial3D.new()
	caliper_material.albedo_color = Color(0.72, 0.095, 0.035)
	caliper_material.roughness = 0.46
	var caliper := MeshInstance3D.new()
	var caliper_mesh := BoxMesh.new()
	caliper_mesh.size = Vector3(0.11, radius * 0.38, 0.12)
	caliper.mesh = caliper_mesh
	caliper.position = Vector3(outward * 0.14, -radius * 0.24, radius * 0.43)
	caliper.material_override = caliper_material
	parent.add_child(caliper)


func _add_widebody_arches(radius: float, paint: Material) -> void:
	# Segmentos arredondados sobre cada roda formam alargadores sem texturas pesadas.
	for side in [-1.0, 1.0]:
		for wheel_z in [-1.25, 1.25]:
			for segment in range(9):
				var angle := PI * float(segment) / 8.0
				var flare := MeshInstance3D.new()
				var flare_mesh := SphereMesh.new()
				flare_mesh.radius = 1.0
				flare_mesh.height = 2.0
				flare.mesh = flare_mesh
				var arch_radius := radius * 1.13
				flare.position = Vector3(side * 1.015, radius + sin(angle) * arch_radius, wheel_z + cos(angle) * arch_radius)
				flare.scale = Vector3(0.052, 0.067, 0.105)
				flare.rotation.x = angle
				flare.material_override = paint
				_visual_root.add_child(flare)


func _add_realism_details() -> void:
	# Detalhes leves e compartilhados pelos 30 carros, sem alterar a pintura.
	var dark_trim := Color(0.025, 0.03, 0.035)
	var dark_trim_material := StandardMaterial3D.new()
	dark_trim_material.albedo_color = dark_trim
	var glass_color := Color(0.025, 0.075, 0.095)
	var chrome_color := Color(0.48, 0.52, 0.56)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.045, 0.34, 0.58), Vector3(side * 0.755, 1.22, -0.48), glass_color)
		_add_box(Vector3(0.045, 0.32, 0.48), Vector3(side * 0.755, 1.21, 0.34), glass_color)
		_add_box(Vector3(0.025, 0.42, 1.48), Vector3(side * 0.965, 0.69, 0.02), dark_trim)
		_add_box(Vector3(0.055, 0.045, 0.22), Vector3(side * 0.985, 0.86, 0.42), chrome_color)
		_add_ellipsoid(Vector3(side * 1.02, 1.10, -0.78), Vector3(0.18, 0.09, 0.22), dark_trim_material)
		_add_box(Vector3(0.045, 0.10, 0.12), Vector3(side * 1.00, 1.08, -0.78), chrome_color)
	# Grade dianteira em lâminas, acabamento inferior e difusor.
	for y_offset in [0.52, 0.58, 0.64]:
		_add_box(Vector3(0.68, 0.018, 0.025), Vector3(0, y_offset, -2.078), Color(0.24, 0.26, 0.28))
	_add_box(Vector3(1.82, 0.07, 0.24), Vector3(0, 0.30, -1.96), dark_trim)
	_add_box(Vector3(1.68, 0.09, 0.24), Vector3(0, 0.29, 1.91), dark_trim)
	for x in [-0.48, -0.16, 0.16, 0.48]:
		_add_box(Vector3(0.055, 0.10, 0.18), Vector3(x, 0.27, 1.94), Color(0.12, 0.13, 0.14))
	# Assinaturas luminosas dianteiras e traseiras.
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.34, 0.035, 0.055), Vector3(side * 0.62, 0.79, -1.99), Color(0.88, 0.94, 1.0), true)
		_add_box(Vector3(0.38, 0.055, 0.055), Vector3(side * 0.62, 0.70, 1.985), Color(0.95, 0.025, 0.018), true)
	if selected_car != 10:
		for side in [-1.0, 1.0]:
			_add_box(Vector3(0.025, 0.012, 0.58), Vector3(side * 0.72, 0.995, -1.13), Color(0.22, 0.22, 0.23))
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.025, 0.16, 0.42), Vector3(side * 0.985, 0.48, -1.35), dark_trim)

func _add_car_glass_and_trim(paint: Material) -> void:
	# Vidros separados e acabamento escuro dão leitura melhor à cabine sem alterar a pintura.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.018, 0.045, 0.065)
	glass.metallic = 0.38
	glass.roughness = 0.12
	glass.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	glass.albedo_color = Color(0.10, 0.22, 0.28, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(Vector3(1.18, 0.39, 0.055), Vector3(0, 1.24, -0.91), glass)
	_add_box(Vector3(1.12, 0.34, 0.055), Vector3(0, 1.22, 0.70), glass)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.045, 0.48, 1.22), Vector3(side * 0.735, 1.20, -0.10), glass)
		_add_box(Vector3(0.10, 0.09, 1.55), Vector3(side * 0.91, 0.55, 0.0), Color(0.055, 0.06, 0.065))
	# Grade dianteira, difusor traseiro e ponteiras de escape.
	_add_box(Vector3(0.82, 0.22, 0.055), Vector3(0, 0.59, -2.045), Color(0.018, 0.02, 0.023))
	_add_box(Vector3(1.25, 0.10, 0.10), Vector3(0, 0.34, 1.91), Color(0.035, 0.04, 0.045))
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.48, 0.51, 0.55)
	chrome.metallic = 0.88
	chrome.roughness = 0.2
	for side in [-1.0, 1.0]:
		_add_cylinder(Vector3(side * 0.58, 0.48, 2.02), 0.075, 0.16, chrome, Vector3(90, 0, 0))
	# Pequenas linhas de capô só aparecem nos carros com capô fechado.
	if selected_car != 10:
		for side in [-1.0, 1.0]:
			_add_box(Vector3(0.035, 0.012, 0.72), Vector3(side * 0.62, 0.985, -1.08), Color(0.18, 0.18, 0.19))

func _update_gear_and_wheels(delta: float, steering: float) -> void:
	var kmh: float = abs(speed) * 3.6
	if not manual_transmission:
		if speed < -0.5:
			current_gear = -1
		elif kmh < 8.0:
			current_gear = 1
		else:
			current_gear = clampi(int(kmh / 48.0) + 1, 1, 6)
	var gear_rpm_factor: float = clampf((kmh / maxf(max_speed * 3.6, 1.0)) * (7.0 / maxf(float(current_gear), 1.0)), 0.0, 1.0)
	engine_rpm_value = int(clampf(850.0 + gear_rpm_factor * 6750.0 + Input.get_action_strength("accelerate") * 650.0, 850.0, 8500.0))
	var gear_limits: Array[float] = [0.0, 0.20, 0.36, 0.53, 0.70, 0.86, 1.0]
	var gear_limit_speed: float = max_speed * (gear_limits[clampi(current_gear, 1, 6)] if manual_transmission else 1.0)
	_rev_limiter_active = Input.get_action_strength("accelerate") > 0.55 and speed > 0.0 and speed >= gear_limit_speed * 0.985 and engine_rpm_value >= 8100
	_wheel_roll += (speed / 0.42) * delta
	if _steering_wheel != null:
		_steering_wheel.rotation.z = -steering * 0.72
	for i in range(_wheel_pivots.size()):
		var front_wheel: bool = i % 2 == 0
		_wheel_pivots[i].rotation.y = -steering * 0.48 if front_wheel else 0.0
		_wheel_roll_nodes[i].rotation.x = _wheel_roll

func _add_supra_twin_turbos() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.58, 0.62, 0.66)
	metal.metallic = 0.92
	metal.roughness = 0.22
	var dark_metal := StandardMaterial3D.new()
	dark_metal.albedo_color = Color(0.12, 0.13, 0.15)
	dark_metal.metallic = 0.8
	for x in [-0.43, 0.43]:
		_add_ellipsoid(Vector3(x, 1.02, -1.05), Vector3(0.25, 0.22, 0.25), dark_metal)
		_add_cylinder(Vector3(x, 1.20, -1.05), 0.105, 0.32, metal, Vector3(0, 0, 90))
		_add_ellipsoid(Vector3(x, 1.36, -1.05), Vector3(0.17, 0.12, 0.17), metal)
		_add_cylinder(Vector3(x, 1.49, -1.05), 0.085, 0.24, dark_metal)
	_add_box(Vector3(0.12, 0.10, 0.55), Vector3(0, 1.05, -1.52), Color(0.22, 0.23, 0.24))
	_add_box(Vector3(1.55, 0.045, 0.08), Vector3(0, 0.98, -1.70), Color(0.78, 0.78, 0.72))

func _add_charger_blower() -> void:
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.72, 0.75, 0.79)
	chrome.metallic = 0.96
	chrome.roughness = 0.16
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.045, 0.045, 0.05)
	black.metallic = 0.72
	_add_box(Vector3(0.78, 0.20, 0.72), Vector3(0, 1.02, -0.92), black)
	_add_box(Vector3(0.62, 0.16, 0.46), Vector3(0, 1.18, -0.94), chrome)
	_add_cylinder(Vector3(0, 1.40, -0.94), 0.20, 0.42, chrome)
	_add_box(Vector3(0.92, 0.12, 0.36), Vector3(0, 1.64, -0.94), chrome)
	_add_box(Vector3(0.78, 0.08, 0.20), Vector3(0, 1.73, -0.94), black)
	for x in [-0.25, -0.08, 0.08, 0.25]:
		_add_box(Vector3(0.035, 0.045, 0.24), Vector3(x, 1.79, -0.94), chrome)
	_add_box(Vector3(0.12, 0.10, 0.50), Vector3(-0.62, 0.95, -0.92), chrome)
	_add_box(Vector3(0.12, 0.10, 0.50), Vector3(0.62, 0.95, -0.92), chrome)

func _add_cylinder(at: Vector3, radius: float, height: float, material: Material, rotation: Vector3 = Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	part.mesh = cylinder
	part.position = at
	part.rotation_degrees = rotation
	part.material_override = material
	_visual_root.add_child(part)

func _add_ellipsoid(at: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	part.mesh = sphere
	part.position = at
	part.scale = dimensions
	part.material_override = material
	_visual_root.add_child(part)

func _add_box(dimensions: Vector3, at: Vector3, color_or_material: Variant, emissive: bool = false) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = at

	var material: Material
	if color_or_material is Material:
		material = color_or_material
	else:
		var standard_material := StandardMaterial3D.new()
		standard_material.albedo_color = color_or_material
		standard_material.roughness = 0.28
		if emissive:
			standard_material.emission_enabled = true
			standard_material.emission = color_or_material * 0.35
		material = standard_material

	mesh_instance.material_override = material
	_visual_root.add_child(mesh_instance)


func _toggle_vehicle_mode() -> void:
	if not _on_foot:
		if absf(speed) > 1.0:
			return
		_parked_vehicle_transform = global_transform
		_on_foot = true
		# Mantém uma cópia visual do veículo no local onde foi estacionado.
		# O personagem pode se afastar sem levar o carro junto nem fazê-lo sumir.
		if _parked_vehicle_visual != null and is_instance_valid(_parked_vehicle_visual):
			_parked_vehicle_visual.queue_free()
			_parked_vehicle_visual = null
		if _visual_root != null:
			_parked_vehicle_visual = _visual_root.duplicate() as Node3D
			if _parked_vehicle_visual != null:
				get_parent().add_child(_parked_vehicle_visual)
				_parked_vehicle_visual.global_transform = _parked_vehicle_transform
				_parked_vehicle_visual.visible = true
			_visual_root.visible = false
		_driver_avatar = Node3D.new()
		_driver_avatar.name = "PlayerOnFoot"
		add_child(_driver_avatar)
		var body_mesh := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.28
		capsule.height = 1.25
		body_mesh.mesh = capsule
		body_mesh.position.y = 0.78
		var body_mat := StandardMaterial3D.new()
		body_mat.albedo_color = Color(0.16, 0.38, 0.82)
		body_mesh.material_override = body_mat
		_driver_avatar.add_child(body_mesh)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.19
		head_mesh.height = 0.38
		head.mesh = head_mesh
		head.position.y = 1.55
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.72, 0.53, 0.39)
		head.material_override = skin
		_driver_avatar.add_child(head)
		# Posiciona o personagem junto à porta do motorista, mantendo o carro estacionado.
		global_position = _parked_vehicle_transform.origin + _parked_vehicle_transform.basis.x * 2.15 + Vector3(0.0, 0.05, 0.0)
		velocity = Vector3.ZERO
		speed = 0.0
	else:
		if global_position.distance_to(_parked_vehicle_transform.origin) > 4.5:
			return
		_on_foot = false
		if _driver_avatar != null:
			_driver_avatar.queue_free()
			_driver_avatar = null
		if _parked_vehicle_visual != null and is_instance_valid(_parked_vehicle_visual):
			_parked_vehicle_visual.queue_free()
			_parked_vehicle_visual = null
		global_transform = _parked_vehicle_transform
		velocity = Vector3.ZERO
		speed = 0.0
		if _visual_root != null:
			_visual_root.visible = true

func _update_on_foot(delta: float) -> void:
	var move_x := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var move_z := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
	if absf(move_x) < 0.12:
		move_x = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	if absf(move_z) < 0.12:
		move_z = float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var device := pads[0]
		var left_x := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		var left_y := Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		if absf(left_x) > 0.16:
			move_x = left_x
		if absf(left_y) > 0.16:
			move_z = -left_y
	var input_dir := Vector3(move_x, 0.0, -move_z).limit_length()
	var camera_basis := Basis(Vector3.UP, camera_yaw)
	var direction := camera_basis * input_dir
	velocity.x = direction.x * 5.0
	velocity.z = direction.z * 5.0
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	if _driver_avatar != null and direction.length() > 0.1:
		_driver_avatar.rotation.y = atan2(direction.x, direction.z)
	_update_camera(delta)
	_update_footsteps(delta, input_dir.length() > 0.12)

func _setup_gamepad_controls() -> void:
	# Mapeamento padrão para controles USB compatíveis com o layout PlayStation.
	var actions := ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "shift_up", "shift_down", "horn", _camera_toggle_joy_action, _camera_lock_key_action]
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	if not InputMap.has_action("enter_exit_vehicle"):
		InputMap.add_action("enter_exit_vehicle")
	_add_joy_button("enter_exit_vehicle", 0) # X: sair/entrar no carro
	_add_key("enter_exit_vehicle", KEY_I) # PC: I entra/sai do carro
	_add_key("enter_exit_vehicle", KEY_X) # X continua como tecla alternativa
	_add_joy_button(_camera_toggle_joy_action, 2) # Quadrado alterna a câmera
	_add_joy_axis("steer_left", 0, -1.0)
	_add_joy_axis("steer_right", 0, 1.0)
	_add_joy_axis("brake", 4, 1.0) # L2: freio e ré no automático
	_add_joy_axis("accelerate", 5, 1.0) # R2: acelerar
	_add_joy_button("shift_down", 9) # L1: reduzir marcha
	_add_joy_button("shift_up", 10) # R1: aumentar marcha
	_add_joy_button("horn", 7) # L3: buzina; R3 fica para a garagem
	_add_key("horn", KEY_H) # PC: tecla H
	_add_key("shift_down", KEY_Q)
	_add_key("shift_up", KEY_E)
	_add_key(_camera_toggle_joy_action, KEY_C)
	_add_key(_camera_lock_key_action, KEY_K) # PC: K trava/destrava a câmera

func _add_joy_button(action: String, button_number: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button_number
	if not InputMap.action_get_events(action).any(func(existing): return existing is InputEventJoypadButton and existing.button_index == button_number):
		InputMap.action_add_event(action, event)

func _add_key(action: String, key_code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key_code
	if not InputMap.action_get_events(action).any(func(existing): return existing is InputEventKey and existing.physical_keycode == key_code):
		InputMap.action_add_event(action, event)

func set_manual_transmission(enabled: bool) -> void:
	manual_transmission = enabled
	current_gear = clampi(current_gear, 1, 6)

func respawn_to(position_to: Vector3 = Vector3(0, 1.1, 30), rotation_to: Vector3 = Vector3.ZERO) -> void:
	global_position = position_to
	global_rotation = rotation_to
	velocity = Vector3.ZERO
	speed = 0.0
	current_gear = 1
	if camera != null:
		camera.global_position = global_position + Vector3(0, 3.4, 4.2)

func _add_joy_axis(action: String, axis_number: int, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis_number
	event.axis_value = direction
	if not InputMap.action_get_events(action).any(func(existing): return existing is InputEventJoypadMotion and existing.axis == axis_number and signf(existing.axis_value) == direction):
		InputMap.action_add_event(action, event)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == 13:
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _last_dpad_left_ms <= 350:
			camera_control_locked = false
			reset_camera_position()
			_last_dpad_left_ms = -1000
		else:
			camera_control_locked = not camera_control_locked
			_last_dpad_left_ms = now_ms
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and _on_foot and event.position.x < get_viewport().get_visible_rect().size.x * 0.58 and not camera_control_locked:
		_camera_yaw_target -= event.relative.x * 0.006
		_camera_pitch_target = clampf(_camera_pitch_target - event.relative.y * 0.004, -0.65, 0.65)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_camera_active = event.pressed
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _mouse_camera_active else Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and _mouse_camera_active and not camera_control_locked:
		_camera_yaw_target -= event.relative.x * 0.004
		_camera_pitch_target = clampf(_camera_pitch_target - event.relative.y * 0.003, -0.65, 0.65)

func _update_camera_input(delta: float) -> void:
	if Input.is_action_just_pressed(_camera_toggle_joy_action):
		camera_view_mode = (camera_view_mode + 1) % 2
	if Input.is_action_just_pressed(_camera_lock_key_action):
		camera_control_locked = not camera_control_locked
	if camera_control_locked:
		return
	var pads := Input.get_connected_joypads()
	if not pads.is_empty() and not _mouse_camera_active:
		var device: int = pads[0]
		var look_x := Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)
		var look_y := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		if absf(look_x) > 0.14:
			_camera_yaw_target -= look_x * 2.4 * delta
		if absf(look_y) > 0.14:
			_camera_pitch_target = clampf(_camera_pitch_target + look_y * 1.5 * delta, -0.22, 0.62)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ForzaChaseCamera"
	camera.fov = 76.0
	camera.current = true
	camera.top_level = true
	add_child(camera)
	camera.global_position = global_position + Vector3(0, 3.4, 4.2)

func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var input_smoothing: float = 1.0 - exp(-delta * 10.0)
	camera_yaw = lerp_angle(camera_yaw, _camera_yaw_target, input_smoothing)
	camera_pitch = lerpf(camera_pitch, _camera_pitch_target, input_smoothing)
	if _on_foot:
		var foot_target := global_position + Vector3(0, 1.52, 0)
		if camera_view_mode == 2:
			var first_person_basis := Basis(Vector3.UP, camera_yaw) * Basis(Vector3.RIGHT, camera_pitch)
			var first_person_transform := Transform3D(first_person_basis, foot_target)
			camera.global_transform = camera.global_transform.interpolate_with(first_person_transform, clampf(delta * 12.0, 0.0, 1.0))
		else:
			var foot_offset := Basis(Vector3.UP, camera_yaw) * Vector3(0, 2.2, 4.0)
			camera.global_position = camera.global_position.lerp(foot_target + foot_offset, clampf(delta * 6.0, 0.0, 1.0))
			camera.look_at(global_position + Vector3(0, 1.15, 0), Vector3.UP)
		return
	var speed_factor: float = clampf(abs(speed) / maxf(max_speed, 1.0), 0.0, 1.0)
	if camera_control_locked:
		_camera_yaw_target = global_rotation.y
		_camera_curve_yaw = lerpf(_camera_curve_yaw, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	else:
		var steering_for_camera: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
		var curve_target: float = -steering_for_camera * clampf(speed_factor, 0.0, 1.0) * 0.30
		_camera_curve_yaw = lerpf(_camera_curve_yaw, curve_target, clampf(delta * 2.8, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, 76.0 + speed_factor * 1.5, clampf(delta * 2.0, 0.0, 1.0))
	if camera_view_mode == 2:
		# Primeira pessoa dentro da cabine.
		camera.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.46, 0.38))
		return
	var base_distance: float = [4.2, 5.8, 7.4][camera_distance_mode]
	if camera_view_mode == 1:
		base_distance = 7.4
	var reverse_target_yaw: float = PI if speed < -0.5 else 0.0
	_reverse_camera_yaw = lerp_angle(_reverse_camera_yaw, reverse_target_yaw, clampf(delta * 4.5, 0.0, 1.0))
	var target: Vector3 = global_position + Vector3(0, 1.22, 0) - global_transform.basis.z * (2.2 + speed_factor)
	var orbit := Basis(Vector3.UP, camera_yaw + _camera_curve_yaw + _reverse_camera_yaw)
	var orbit_offset := orbit * Vector3(0, 0, base_distance + speed_factor * 0.55)
	var height := base_distance * (0.92 if camera_view_mode == 1 else 0.43) + speed_factor * 0.30
	if camera_view_mode == 1:
		orbit_offset = Basis(Vector3.UP, camera_yaw + _camera_curve_yaw + _reverse_camera_yaw) * Vector3(0, 0, base_distance * 0.28)
	var pitch_offset := Vector3(0, sin(camera_pitch) * base_distance, 0)
	var desired: Vector3 = target + orbit_offset + Vector3(0, height, 0) + pitch_offset
	var follow_amount: float = 1.0 - exp(-delta * 5.5)
	camera.global_position = camera.global_position.lerp(desired, follow_amount)
	var desired_transform := camera.global_transform.looking_at(target, Vector3.UP)
	camera.global_transform = camera.global_transform.interpolate_with(desired_transform, follow_amount)

func _update_controller_rumble(delta: float) -> void:
	var speed_kmh: float = abs(speed) * 3.6
	var speed_factor: float = clampf((speed_kmh - 60.0) / 100.0, 0.0, 1.0)
	_limiter_rumble_timer -= delta
	if _rev_limiter_active:
		if _limiter_rumble_timer <= 0.0:
			_limiter_rumble_timer = 0.075
			_limiter_phase = fmod(_limiter_phase + 1.0, 2.0)
			for device in Input.get_connected_joypads():
				if _limiter_phase < 1.0:
					Input.start_joy_vibration(device, 0.48, 0.78, 0.055)
				else:
					Input.stop_joy_vibration(device)
		return
	_limiter_phase = 0.0
	_rumble_timer -= delta
	if _rumble_timer > 0.0:
		return
	_rumble_timer = 0.14
	if speed_kmh < 60.0:
		for device in Input.get_connected_joypads():
			Input.stop_joy_vibration(device)
		return
	var intensity: float = lerpf(0.06, 0.6375, speed_factor)
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, intensity * 0.45, intensity, 0.18)

func toggle_camera_control_lock() -> bool:
	camera_control_locked = not camera_control_locked
	return camera_control_locked

func toggle_camera_view() -> void:
	if _on_foot:
		camera_view_mode = 2 if camera_view_mode != 2 else 0
	else:
		camera_view_mode = (camera_view_mode + 1) % 3

func reset_camera_position() -> void:
	camera_yaw = 0.0
	_camera_yaw_target = 0.0
	_camera_curve_yaw = 0.0
	camera_pitch = 0.12
	_camera_pitch_target = 0.12
	camera_view_mode = 0
	_reverse_camera_yaw = 0.0

func set_camera_distance(mode: int) -> void:
	camera_distance_mode = clampi(mode, 0, 2)

func _build_engine_audio() -> void:
	_engine_player = AudioStreamPlayer.new()
	_engine_player.name = "EngineSound"
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.18
	_engine_player.stream = generator
	_engine_player.volume_db = 1.5
	add_child(_engine_player)
	_engine_player.play()
	_engine_playback = _engine_player.get_stream_playback() as AudioStreamGeneratorPlayback



func _build_footstep_audio() -> void:
	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.name = "FootstepSound"
	_footstep_player.volume_db = -4.0
	add_child(_footstep_player)

func _update_footsteps(delta: float, is_walking: bool) -> void:
	if not _on_foot or not is_walking or not is_on_floor():
		_footstep_timer = 0.0
		return
	_footstep_timer -= delta
	if _footstep_timer <= 0.0:
		_footstep_timer = 0.43
		_play_footstep()

func _play_footstep() -> void:
	if _footstep_player == null:
		return
	var on_road := (absf(global_position.x) < 17.0 and absf(global_position.z) < 220.0) or (absf(global_position.z + 205.0) < 15.0 and absf(global_position.x) < 125.0) or ((absf(global_position.x - 108.0) < 15.0 or absf(global_position.x + 108.0) < 15.0) and global_position.z < -185.0)
	var sample_rate := 22050
	var sample_count := 3000 if on_road else 3600
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var envelope := exp(-t * (25.0 if on_road else 18.0))
		var noise := _footstep_rng.randf_range(-1.0, 1.0)
		var thump := sin(TAU * (105.0 if on_road else 72.0) * t) * (0.34 if on_road else 0.48)
		var grit := noise * (0.12 if on_road else 0.30)
		var sample_value := clampf((thump + grit) * envelope, -1.0, 1.0)
		var packed := int(sample_value * 32767.0)
		bytes.encode_s16(i * 2, packed)
	var step_stream := AudioStreamWAV.new()
	step_stream.format = AudioStreamWAV.FORMAT_16_BITS
	step_stream.mix_rate = sample_rate
	step_stream.stereo = false
	step_stream.data = bytes
	_footstep_player.stream = step_stream
	_footstep_player.play()

func _build_horn_audio() -> void:
	_horn_player = AudioStreamPlayer.new()
	_horn_player.name = "HornSound"
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.12
	_horn_player.stream = generator
	_horn_player.volume_db = 0.5
	add_child(_horn_player)
	_horn_player.play()
	_horn_playback = _horn_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _update_horn_audio(delta: float) -> void:
	if _horn_playback == null:
		return
	var pressed := Input.is_action_pressed("horn")
	_horn_envelope = move_toward(_horn_envelope, 1.0 if pressed else 0.0, delta * (14.0 if pressed else 7.0))
	var frames: int = _horn_playback.get_frames_available()
	for i in range(frames):
		var tone_a := sin(_horn_phase_a)
		var tone_b := sin(_horn_phase_b)
		var sample := (tone_a * 0.55 + tone_b * 0.45) * 0.24 * _horn_envelope
		_horn_playback.push_frame(Vector2(sample, sample))
		_horn_phase_a = fmod(_horn_phase_a + TAU * 440.0 / 22050.0, TAU)
		_horn_phase_b = fmod(_horn_phase_b + TAU * 554.37 / 22050.0, TAU)

func _update_engine_audio(delta: float) -> void:
	if _engine_playback == null:
		return
	_engine_time += delta
	var frames: int = _engine_playback.get_frames_available()
	var rpm_factor: float = clampf(float(engine_rpm_value - 850) / 7650.0, 0.0, 1.0)
	var throttle_input: float = Input.get_action_strength("accelerate")
	var frequency: float = 30.0 + rpm_factor * 172.0 + throttle_input * 25.0
	_engine_start_timer = maxf(0.0, _engine_start_timer - delta)
	_engine_start_envelope = move_toward(_engine_start_envelope, 1.0, delta * 0.9)
	var amplitude: float = (0.025 + rpm_factor * 0.085 + throttle_input * 0.048) * 1.35
	if _engine_start_timer > 0.0:
		var start_progress := 1.0 - (_engine_start_timer / 1.35)
		frequency = lerpf(66.0, frequency, clampf(start_progress * 1.6, 0.0, 1.0))
		amplitude *= 0.32 + 0.68 * start_progress
	else:
		amplitude *= _engine_start_envelope

	# Perfis sintetizados diferentes por família de motor.
	var fundamental_mix := 0.48
	var second_mix := 0.25
	var third_mix := 0.13
	var fourth_mix := 0.07
	var low_mix := 0.07
	var intake_tone := 0.0
	var intake_mix := 0.0
	match selected_car:
		10: # Supra: seis cilindros em linha, giro alto e assobio de turbo.
			frequency *= 1.12
			fundamental_mix = 0.43
			second_mix = 0.24
			third_mix = 0.18
			fourth_mix = 0.10
			low_mix = 0.035
			intake_tone = 560.0 + rpm_factor * 1050.0 + throttle_input * 620.0
			intake_mix = 0.105
		11: # V8: grave, pulsos mais fortes e blower.
			frequency *= 0.70
			fundamental_mix = 0.48
			second_mix = 0.30
			third_mix = 0.16
			fourth_mix = 0.04
			low_mix = 0.19
			intake_tone = 145.0 + rpm_factor * 360.0 + throttle_input * 250.0
			intake_mix = 0.12
		1, 4, 6, 8, 14, 17, 21, 24:
			frequency *= 0.79
			fundamental_mix = 0.54
			second_mix = 0.28
			third_mix = 0.12
			low_mix = 0.17
		2, 3, 5, 7, 9, 13, 15, 18, 25, 27:
			frequency *= 1.09
			fundamental_mix = 0.43
			second_mix = 0.25
			third_mix = 0.19
			fourth_mix = 0.09
			low_mix = 0.04

	# Troca de marcha produz uma pequena queda/estalo, sem interromper o motor.
	if current_gear != _audio_last_gear:
		_audio_last_gear = current_gear
		_shift_audio_envelope = 1.0
	_shift_audio_envelope = move_toward(_shift_audio_envelope, 0.0, delta * 4.8)

	var limiter_cut := 1.0
	if _rev_limiter_active:
		limiter_cut = 0.22 if fmod(_engine_time * 13.0, 1.0) < 0.44 else 1.0
		frequency *= 0.96 if limiter_cut < 0.5 else 1.015
		amplitude *= limiter_cut

	for i in range(frames):
		var fundamental := sin(_engine_phase)
		var second_harmonic := sin(_engine_phase * 2.01)
		var third_harmonic := sin(_engine_phase * 3.02)
		var fourth_harmonic := sin(_engine_phase * 4.04)
		var crank_pulse := 0.82 + 0.18 * sin(_engine_phase * 0.5)
		var wave := (fundamental * fundamental_mix + second_harmonic * second_mix + third_harmonic * third_mix + fourth_harmonic * fourth_mix + sin(_engine_phase * 0.5) * low_mix) * crank_pulse
		if intake_mix > 0.0:
			wave += sin(_engine_secondary_phase) * intake_mix
		var shift_pop := sin(_engine_phase * 3.7) * _shift_audio_envelope * 0.16
		var sample := clampf((wave + shift_pop) * amplitude, -0.95, 0.95)
		_engine_playback.push_frame(Vector2(sample, sample))
		_engine_phase = fmod(_engine_phase + TAU * frequency / 22050.0, TAU)
		_engine_secondary_phase = fmod(_engine_secondary_phase + TAU * intake_tone / 22050.0, TAU)
