extends RefCounted
class_name WorldRegions

static func build(parent: Node3D, extent: float, low_detail: bool = false) -> void:
	_add_coast(parent, extent)
	_add_village(parent)
	_add_festival(parent)
	if not low_detail:
		_add_mountain_ranges(parent, extent)
		_add_scenic_roads(parent, extent)

static func _box(parent: Node3D, name: String, pos: Vector3, dims: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	var mesh := BoxMesh.new()
	mesh.size = dims
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node

static func _add_coast(parent: Node3D, extent: float) -> void:
	var water_x := extent * 0.70
	var water := _box(parent, "CoastalWater", Vector3(water_x + (extent - water_x) * 0.5, -0.025, 40.0), Vector3((extent - water_x) + 12.0, 0.04, extent * 1.55), Color(0.035, 0.34, 0.55))
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.025, 0.25, 0.43)
	water_material.metallic = 0.18
	water_material.roughness = 0.22
	water.material_override = water_material
	_box(parent, "SandyShore", Vector3(water_x - 7.0, 0.005, 40.0), Vector3(14.0, 0.06, extent * 1.55), Color(0.76, 0.66, 0.43))
	_box(parent, "WetSandLine", Vector3(water_x - 0.8, 0.042, 40.0), Vector3(1.2, 0.025, extent * 1.52), Color(0.48, 0.48, 0.38))
	# Pequeno píer com tábuas simples, sem texturas pesadas.
	_box(parent, "MarinaPier", Vector3(water_x + 9.0, 0.20, 40.0), Vector3(22.0, 0.28, 5.0), Color(0.34, 0.22, 0.13))
	for plank in range(10):
		_box(parent, "PierPlank_%d" % plank, Vector3(water_x + 9.0, 0.36, 37.8 + float(plank) * 0.48), Vector3(21.5, 0.035, 0.055), Color(0.52, 0.36, 0.22))
	for support in [-8.0, 0.0, 8.0]:
		_box(parent, "PierSupport_%d" % int(support), Vector3(water_x + 1.0 + support, -0.45, 40.0), Vector3(0.28, 1.2, 0.28), Color(0.20, 0.14, 0.09))
	# Small marina buildings on the land side of the coast.
	for i in range(3):
		var z := -105.0 + float(i) * 95.0
		_box(parent, "MarinaBuilding_%d" % i, Vector3(water_x - 42.0, 3.0, z), Vector3(18.0, 6.0, 15.0), [Color(0.83, 0.78, 0.65), Color(0.72, 0.75, 0.77), Color(0.86, 0.82, 0.70)][i])
		_box(parent, "MarinaRoof_%d" % i, Vector3(water_x - 42.0, 6.7, z), Vector3(19.0, 1.2, 16.0), Color(0.48, 0.18, 0.12))
		_box(parent, "MarinaWindow_%d" % i, Vector3(water_x - 42.0, 3.2, z - 7.62), Vector3(10.0, 2.6, 0.12), Color(0.035, 0.12, 0.17))
		_box(parent, "MarinaWindowFrame_%d" % i, Vector3(water_x - 42.0, 3.2, z - 7.72), Vector3(10.5, 2.9, 0.08), Color(0.88, 0.84, 0.73))
		_box(parent, "MarinaAwning_%d" % i, Vector3(water_x - 42.0, 1.5, z - 8.2), Vector3(12.0, 0.18, 2.0), Color(0.72, 0.22, 0.12))

static func _add_village(parent: Node3D) -> void:
	_box(parent, "VillageAccessRoad", Vector3(190, 0.08, -205), Vector3(150, 0.14, 16), Color(0.105, 0.11, 0.12))
	var palette: Array[Color] = [Color(0.78, 0.60, 0.43), Color(0.76, 0.73, 0.61), Color(0.64, 0.70, 0.68), Color(0.82, 0.75, 0.61)]
	var positions: Array[Vector3] = [
		Vector3(150, 3.2, -265), Vector3(195, 3.2, -265),
		Vector3(150, 3.2, -145), Vector3(195, 3.2, -145),
		Vector3(245, 3.2, -205)
	]
	for i in range(positions.size()):
		var p := positions[i]
		_box(parent, "VillageHouse_%d" % i, p, Vector3(24, 6.4, 20), palette[i % palette.size()])
		_box(parent, "VillageRoof_%d" % i, p + Vector3(0, 3.8, 0), Vector3(26, 1.2, 22), Color(0.42, 0.17, 0.12))
		_box(parent, "VillageDoor_%d" % i, p + Vector3(0, -1.2, 10.1), Vector3(2.4, 3.2, 0.25), Color(0.20, 0.12, 0.08))
		# Janelas com molduras e peitoris para fachadas menos chapadas.
		for side in [-1.0, 1.0]:
			_box(parent, "VillageWindow_%d_%d" % [i, int(side)], p + Vector3(side * 7.0, 0.2, 10.16), Vector3(4.2, 2.5, 0.18), Color(0.045, 0.12, 0.17))
			_box(parent, "VillageWindowFrame_%d_%d" % [i, int(side)], p + Vector3(side * 7.0, 0.2, 10.28), Vector3(4.55, 2.82, 0.08), Color(0.88, 0.82, 0.69))
			_box(parent, "VillageWindowSill_%d_%d" % [i, int(side)], p + Vector3(side * 7.0, -1.25, 10.34), Vector3(5.0, 0.18, 0.35), Color(0.68, 0.63, 0.54))
		_box(parent, "VillageRoofEave_%d" % i, p + Vector3(0, 3.35, 0), Vector3(27.0, 0.22, 23.0), Color(0.55, 0.23, 0.16))

static func _add_festival(parent: Node3D) -> void:
	_box(parent, "FestivalAccessRoad", Vector3(-190, 0.08, -205), Vector3(150, 0.14, 16), Color(0.105, 0.11, 0.12))
	_box(parent, "FestivalPaddock", Vector3(-225, 0.10, -205), Vector3(105, 0.20, 76), Color(0.22, 0.23, 0.24))
	_box(parent, "FestivalStage", Vector3(-225, 2.0, -238), Vector3(42, 4.0, 8), Color(0.12, 0.16, 0.22))
	_box(parent, "FestivalArchTop", Vector3(-225, 9.0, -205), Vector3(34, 2.0, 2.0), Color(0.05, 0.55, 0.78))
	_box(parent, "FestivalArchLeft", Vector3(-241, 4.5, -205), Vector3(2.0, 9.0, 2.0), Color(0.05, 0.55, 0.78))
	_box(parent, "FestivalArchRight", Vector3(-209, 4.5, -205), Vector3(2.0, 9.0, 2.0), Color(0.05, 0.55, 0.78))
	# Painel de palco e pequenas torres laterais para dar escala ao festival.
	_box(parent, "FestivalStageScreen", Vector3(-225, 3.0, -233.7), Vector3(18.0, 2.4, 0.18), Color(0.025, 0.06, 0.09))
	_box(parent, "FestivalStageTrim", Vector3(-225, 0.0, -233.5), Vector3(44.0, 0.35, 8.5), Color(0.035, 0.04, 0.05))
	for side in [-1.0, 1.0]:
		_box(parent, "FestivalTower_%d" % int(side), Vector3(-225.0 + side * 25.0, 4.0, -238.0), Vector3(3.0, 8.0, 3.0), Color(0.08, 0.10, 0.14))
		_box(parent, "FestivalBanner_%d" % int(side), Vector3(-225.0 + side * 25.0, 6.0, -236.35), Vector3(2.2, 2.8, 0.08), Color(0.04, 0.42, 0.62))


static func _add_mountain_ranges(parent: Node3D, extent: float) -> void:
	# Silhuetas low-poly ao fundo: poucos meshes, sem colisão e sem sombras.
	var mountain_colors: Array[Color] = [
		Color(0.22, 0.29, 0.27),
		Color(0.28, 0.34, 0.30),
		Color(0.34, 0.39, 0.33)
	]
	var positions: Array[Vector3] = [
		Vector3(-extent * 0.48, 0.0, -extent * 0.48),
		Vector3(-extent * 0.25, 0.0, -extent * 0.58),
		Vector3(0.02 * extent, 0.0, -extent * 0.60),
		Vector3(extent * 0.34, 0.0, -extent * 0.48),
		Vector3(-extent * 0.58, 0.0, -extent * 0.10),
		Vector3(-extent * 0.55, 0.0, extent * 0.30),
		Vector3(-extent * 0.30, 0.0, extent * 0.55),
		Vector3(0.02 * extent, 0.0, extent * 0.58),
		Vector3(extent * 0.34, 0.0, extent * 0.50),
		Vector3(extent * 0.48, 0.0, extent * 0.18)
	]
	for i in range(positions.size()):
		var peak := MeshInstance3D.new()
		peak.name = "DistantMountain_%02d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.0
		cone.height = 1.0
		cone.radial_segments = 7
		cone.rings = 1
		peak.mesh = cone
		var base_radius := extent * (0.095 if i % 3 == 0 else 0.075)
		var mountain_height := extent * (0.18 if i % 3 == 0 else 0.13)
		peak.scale = Vector3(base_radius, mountain_height, base_radius)
		peak.position = positions[i] + Vector3(0.0, mountain_height * 0.5 - 1.0, 0.0)
		peak.rotation.y = float(i) * 0.61
		var material := StandardMaterial3D.new()
		material.albedo_color = mountain_colors[i % mountain_colors.size()]
		material.roughness = 1.0
		peak.material_override = material
		parent.add_child(peak)


static func _add_scenic_roads(parent: Node3D, extent: float) -> void:
	# Estradas secundárias largas e conectadas visualmente à malha principal.
	# A superfície do terreno continua dirigível, mesmo fora do asfalto.
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.105, 0.11, 0.12)
	asphalt.roughness = 0.94
	var shoulder := StandardMaterial3D.new()
	shoulder.albedo_color = Color(0.30, 0.30, 0.27)
	shoulder.roughness = 1.0
	var road_length := minf(extent * 0.72, 620.0)
	var road_width := 17.0
	var segments: Array[Dictionary] = [
		{"at": Vector3(-extent * 0.28, 0.075, 120.0), "angle": -0.22},
		{"at": Vector3(-extent * 0.43, 0.075, -40.0), "angle": -0.62},
		{"at": Vector3(-extent * 0.40, 0.075, -extent * 0.34), "angle": 0.12},
		{"at": Vector3(-extent * 0.12, 0.075, -extent * 0.47), "angle": 0.58},
		{"at": Vector3(extent * 0.24, 0.075, -extent * 0.40), "angle": 0.92}
	]
	for i in range(segments.size()):
		var data: Dictionary = segments[i]
		var road := MeshInstance3D.new()
		road.name = "ScenicRoad_%02d" % i
		var road_mesh := BoxMesh.new()
		road_mesh.size = Vector3(road_width, 0.14, road_length)
		road.mesh = road_mesh
		road.position = data["at"]
		road.rotation.y = float(data["angle"])
		road.material_override = asphalt
		parent.add_child(road)
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.45, 0.025, road_length)
		for side in [-1.0, 1.0]:
			var edge := MeshInstance3D.new()
			edge.name = "ScenicRoadEdge_%02d_%d" % [i, int(side)]
			edge.mesh = edge_mesh
			edge.position = data["at"] + Vector3(side * road_width * 0.5, 0.085, 0.0)
			edge.rotation.y = float(data["angle"])
			edge.material_override = shoulder
			parent.add_child(edge)
