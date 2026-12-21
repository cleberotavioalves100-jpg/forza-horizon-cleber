extends Node3D

var player: CharacterBody3D
var current_mission: int = 0
var mission_areas: Array[Area3D] = []
var mission_keys: Array[String] = ["mission_meet", "mission_village", "mission_festival"]
var mission_rewards: Array[int] = [250, 500, 1000]
var mission_label: Label
var route_root: Node3D
var route_material: StandardMaterial3D
var route_timer: float = 0.0

func _ready() -> void:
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

func _update_route() -> void:
	if route_root == null or player == null or current_mission >= mission_areas.size():
		return
	var destination: Vector3 = mission_areas[current_mission].global_position
	var start_position := player.global_position
	var origin := Vector3(start_position.x, 0.18, start_position.z)
	var target := Vector3(destination.x, 0.18, destination.z)
	var points: Array[Vector3] = [origin]
	# Depois do primeiro evento, a rota acompanha a avenida horizontal até a entrada correta.
	if current_mission >= 1:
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
		Vector3(-225, 0.7, -205)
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
		area.body_entered.connect(_on_checkpoint_entered.bind(i))
		add_child(area)
		mission_areas.append(area)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MissionHUD"
	add_child(layer)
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

func _on_checkpoint_entered(body: Node3D, mission_index: int) -> void:
	if body != player or mission_index != current_mission:
		return
	mission_areas[mission_index].queue_free()
	Localization.add_money(mission_rewards[mission_index])
	current_mission += 1
	_show_mission_intro(current_mission >= mission_keys.size())
	_update_hud()

func _update_hud() -> void:
	if mission_label == null:
		return
	if current_mission >= mission_keys.size():
		mission_label.text = Localization.get_text("missions_complete")
	else:
		mission_label.text = Localization.get_text("event") % [current_mission + 1, mission_keys.size(), Localization.get_text(mission_keys[current_mission])]

func _show_mission_intro(completed: bool = false) -> void:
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
		text_label.text = Localization.get_text("missions_complete_intro")
	else:
		text_label.text = Localization.get_text("mission_intro") % [current_mission + 1, Localization.get_text(mission_keys[current_mission]), mission_rewards[current_mission]]
	card.visible = true
	var timer := get_tree().create_timer(4.0)
	timer.timeout.connect(func():
		if is_instance_valid(card):
			card.visible = false
	)
