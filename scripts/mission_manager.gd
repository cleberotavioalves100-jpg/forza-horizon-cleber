extends Node3D

var player: CharacterBody3D
var current_mission: int = 0
var mission_areas: Array[Area3D] = []
var mission_names: Array[String] = ["Ponto de encontro", "Desafio da vila", "Retorno ao festival"]
var mission_label: Label

func _ready() -> void:
	_build_missions()
	_build_hud()

func set_player(value: CharacterBody3D) -> void:
	player = value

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
	current_mission += 1
	_update_hud()

func _update_hud() -> void:
	if mission_label == null:
		return
	if current_mission >= mission_names.size():
		mission_label.text = "EVENTOS CONCLUÍDOS! VOLTE AO FESTIVAL."
	else:
		mission_label.text = "EVENTO %d/%d  •  %s" % [current_mission + 1, mission_names.size(), mission_names[current_mission]]
