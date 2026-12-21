extends Node3D

var player: CharacterBody3D
var current_mission: int = 0
var mission_areas: Array[Area3D] = []
var mission_keys: Array[String] = ["mission_meet", "mission_village", "mission_festival", "mission_marina", "mission_coast", "mission_highway", "sprint_rural", "drift_docks", "hill_climb", "night_cruise", "airport_run", "coastal_sprint", "forest_route", "precision_drive", "city_loop", "mountain_pass", "festival_challenge", "grand_finale"]
var mission_titles: Array[String] = ["Encontro no festival", "Passeio pela vila", "Festival Horizon", "Marina", "Costa", "Rodovia", "Sprint rural", "Drift no cais", "Subida da serra", "Passeio noturno", "Corrida do aeroporto", "Sprint costeiro", "Rota da floresta", "Direção de precisão", "Volta pela cidade", "Passagem da montanha", "Desafio do festival", "Grande final"]
var mission_rewards: Array[int] = [1400, 2000, 3000, 4200, 5500, 7000, 1800, 2200, 2600, 3000, 3500, 4000, 4500, 5000, 5500, 6000, 6500, 18000]
var mission_label: Label
var guidance_label: Label
var route_root: Node3D
var route_material: StandardMaterial3D
var route_timer: float = 0.0
var _progress_config := ConfigFile.new()
var _progress_path: String = "user://mission_progress.cfg"

func _ready() -> void:
	if _progress_config.load(_progress_path) == OK:
		current_mission = clampi(int(_progress_config.get_value("progress", "current_mission", 0)), 0, mission_keys.size())
	_build_missions()
	_build_hud()
	if not Localization.language_changed.is_connected(_update_hud):
		Localization.language_changed.connect(_update_hud)
	_show_mission_intro()
	route_root = Node3D.new()
	route_root.name = "GroundRoute"
	add_child(route_root)
	route_material = StandardMaterial3D.new()
	route_material.albedo_color = Color(0.04, 0.55, 1.0)
	route_material.emission_enabled = true
	route_material.emission = Color(0.02, 0.28, 0.85)
	route_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func set_player(value: CharacterBody3D) -> void:
	player = value

func _process(delta: float) -> void:
	route_timer -= delta
	if route_timer <= 0.0:
		route_timer = 0.20
		_update_route()
		_update_guidance()

func _update_route() -> void:
	if route_root == null or player == null:
		return
	var destination: Vector3 = Vector3(-225.0, 0.7, -205.0) if current_mission >= mission_areas.size() else mission_areas[current_mission].global_position
	var start_position := player.global_position
	var origin := Vector3(start_position.x, 0.18, start_position.z)
	var target := Vector3(destination.x, 0.18, destination.z)
	var points: Array[Vector3] = [origin]
	# A rota acompanha a avenida e aponta para a entrada correta dos eventos.
	if current_mission == 1 or current_mission == 2:
		points.append(Vector3(start_position.x, 0.18, -205.0))
	points.append(target)
	var route_mesh := ImmediateMesh.new()
	route_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, route_material)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var direction := b - a
		if direction.length() < 0.5:
			continue
		direction = direction.normalized()
		var side := Vector3(-direction.z, 0.0, direction.x) * 0.32
		route_mesh.surface_add_vertex(a + side)
		route_mesh.surface_add_vertex(a - side)
		route_mesh.surface_add_vertex(b + side)
		route_mesh.surface_add_vertex(a - side)
		route_mesh.surface_add_vertex(b - side)
		route_mesh.surface_add_vertex(b + side)
	route_mesh.surface_end()
	var route_visual := route_root.get_node_or_null("RouteLine") as MeshInstance3D
	if route_visual == null:
		route_visual = MeshInstance3D.new()
		route_visual.name = "RouteLine"
		route_root.add_child(route_visual)
	route_visual.mesh = route_mesh

func _build_missions() -> void:
	var positions: Array[Vector3] = [
		Vector3(0, 0.7, -120),
		Vector3(-82, 0.7, -205),
		Vector3(-225, 0.7, -205),
		Vector3(300, 0.7, -105),
		Vector3(285, 0.7, 85),
		Vector3(0, 0.7, 330),
		Vector3(210, 0.7, 300),
		Vector3(345, 0.7, 160),
		Vector3(180, 0.7, -300),
		Vector3(-80, 0.7, -360),
		Vector3(-310, 0.7, -280),
		Vector3(-390, 0.7, 40),
		Vector3(-250, 0.7, 260),
		Vector3(-60, 0.7, 430),
		Vector3(160, 0.7, 430),
		Vector3(390, 0.7, 300),
		Vector3(-225, 0.7, -205),
		Vector3(0, 0.7, -120)
	]
	for i in range(positions.size()):
		var area := Area3D.new()
		area.name = "MissionCheckpoint_%02d" % i
		area.position = positions[i]
		var shape_node := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 8.0
		shape_node.shape = sphere
		area.add_child(shape_node)
		var marker := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 4.8
		ring.outer_radius = 5.5
		marker.mesh = ring
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.08, 0.78, 1.0, 0.85)
		material.emission_enabled = true
		material.emission = Color(0.03, 0.35, 0.65)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		marker.material_override = material
		marker.position.y = 0.2
		area.add_child(marker)
		var destination_sign := Label3D.new()
		destination_sign.name = "DestinationArrow"
		destination_sign.text = "▼\nDESTINO"
		destination_sign.font_size = 48
		destination_sign.pixel_size = 0.006
		destination_sign.position = Vector3(0, 7.0, 0)
		destination_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		destination_sign.modulate = Color(0.25, 0.88, 1.0, 1.0)
		destination_sign.outline_size = 8
		destination_sign.outline_modulate = Color(0.01, 0.08, 0.16, 1.0)
		area.add_child(destination_sign)
		area.body_entered.connect(_on_checkpoint_entered.bind(i))
		add_child(area)
		mission_areas.append(area)
		if i < current_mission:
			area.visible = false
			area.monitoring = false
			area.monitorable = false

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MissionHUD"
	add_child(layer)
	guidance_label = Label.new()
	guidance_label.name = "MissionGuidance"
	guidance_label.anchor_left = 0.5
	guidance_label.anchor_right = 0.5
	guidance_label.offset_left = -220
	guidance_label.offset_right = 220
	guidance_label.offset_top = 48
	guidance_label.offset_bottom = 82
	guidance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guidance_label.add_theme_font_size_override("font_size", 21)
	guidance_label.add_theme_color_override("font_color", Color(0.25, 0.88, 1.0))
	guidance_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.06, 0.95))
	guidance_label.add_theme_constant_override("shadow_offset_x", 2)
	guidance_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(guidance_label)
	mission_label = Label.new()
	mission_label.position = Vector2(0, 82)
	mission_label.size = Vector2(560, 54)
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.anchor_left = 0.5
	mission_label.anchor_right = 0.5
	mission_label.offset_left = -280
	mission_label.offset_right = 280
	mission_label.add_theme_font_size_override("font_size", 22)
	mission_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	layer.add_child(mission_label)
	_update_hud()

func _update_guidance() -> void:
	if guidance_label == null:
		return
	if player == null:
		guidance_label.text = "PREPARANDO GPS..."
		return
	var target: Vector3 = Vector3(-225.0, 0.7, -205.0) if current_mission >= mission_areas.size() else mission_areas[current_mission].global_position
	var offset := target - player.global_position
	var distance := Vector2(offset.x, offset.z).length()
	var direction := Vector2(offset.x, offset.z).normalized()
	var forward := Vector2(-player.global_transform.basis.z.x, -player.global_transform.basis.z.z).normalized()
	var right := Vector2(player.global_transform.basis.x.x, player.global_transform.basis.x.z).normalized()
	var horizontal := direction.dot(right)
	var ahead := direction.dot(forward)
	var angle := rad_to_deg(atan2(horizontal, ahead))
	var arrows := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
	var sector := posmod(int(round(angle / 45.0)), 8)
	var arrow: String = arrows[sector]
	if current_mission >= mission_areas.size():
		guidance_label.text = "%s  VOLTE AO FESTIVAL  •  %.0f m" % [arrow, distance]
	elif distance <= 12.0:
		guidance_label.text = "★ VOCÊ CHEGOU! ENTRE NA ÁREA ★"
	else:
		guidance_label.text = "%s  SIGA A SETA  •  %.0f m" % [arrow, distance]

func _on_checkpoint_entered(body: Node3D, mission_index: int) -> void:
	if body != player or mission_index != current_mission:
		return
	var reward: int = mission_rewards[mission_index]
	mission_areas[mission_index].visible = false
	mission_areas[mission_index].monitoring = false
	mission_areas[mission_index].monitorable = false
	Localization.add_money(reward)
	current_mission += 1
	_progress_config.set_value("progress", "current_mission", current_mission)
	_progress_config.save(_progress_path)
	_show_mission_intro(current_mission >= mission_keys.size(), reward)
	_update_hud()

func reset_missions() -> void:
	current_mission = 0
	for area in mission_areas:
		area.visible = true
		area.monitoring = true
		area.monitorable = true
	_progress_config.set_value("progress", "current_mission", 0)
	_progress_config.save(_progress_path)
	_update_hud()
	_show_mission_intro()

func _update_hud() -> void:
	if mission_label == null:
		return
	if current_mission >= mission_keys.size():
		mission_label.text = "18 MISSÕES CONCLUÍDAS! VOLTE AO FESTIVAL — PRÊMIO FINAL US$ 18.000"
	else:
		mission_label.text = "MISSÃO %02d/18 — %s" % [current_mission + 1, mission_titles[current_mission]]

func _show_mission_intro(completed: bool = false, reward: int = 0) -> void:
	var layer := get_node_or_null("MissionHUD") as CanvasLayer
	if layer == null:
		return
	var card := layer.get_node_or_null("MissionIntro") as PanelContainer
	if card == null:
		card = PanelContainer.new()
		card.name = "MissionIntro"
		card.anchor_left = 0.5
		card.anchor_right = 0.5
		card.anchor_top = 0.20
		card.anchor_bottom = 0.20
		card.offset_left = -230
		card.offset_right = 230
		card.offset_top = 0
		card.offset_bottom = 112
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.015, 0.045, 0.075, 0.94)
		style.border_color = Color(0.12, 0.62, 0.92, 1.0)
		style.set_border_width_all(2)
		style.set_corner_radius_all(12)
		card.add_theme_stylebox_override("panel", style)
		layer.add_child(card)
	var text_label := card.get_node_or_null("MissionText") as Label
	if text_label == null:
		text_label = Label.new()
		text_label.name = "MissionText"
		text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_label.add_theme_font_size_override("font_size", 18)
		card.add_child(text_label)
	if completed:
		text_label.text = "TODAS AS MISSÕES CONCLUÍDAS!\n+$%d\n← VOLTE AO FESTIVAL" % reward
	else:
		text_label.text = "MISSÃO %02d — %s\nRECOMPENSA: US$ %d" % [current_mission + 1, mission_titles[current_mission], reward]
	card.visible = true
	var timer := get_tree().create_timer(4.0)
	timer.timeout.connect(func():
		if is_instance_valid(card):
			card.visible = false
	)
