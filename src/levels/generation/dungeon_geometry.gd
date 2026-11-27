class_name DungeonGeometry
extends Node
## Build matching floor and wall meshes and colliders.

const CELL_SIZE: float = 4.0
const FLOOR_TOP: float = 1.1
const FLOOR_DEPTH: float = 0.2
const WALL_HEIGHT: float = 3.2
const WALL_THICKNESS: float = 0.3
const TORCH_SCENE: PackedScene = preload("res://src/objects/lights/torch_light.tscn")


func build(layout: DungeonLayout, parent: Node3D) -> void:
	assert(layout.accepted)
	var floor_body: StaticBody3D = _body("Floor", Layers.GROUND, parent)
	var wall_body: StaticBody3D = _body("Walls", Layers.WALL, parent)
	var floor_material: StandardMaterial3D = _material(Color(0.29, 0.27, 0.23))
	var wall_material: StandardMaterial3D = _material(Color(0.19, 0.21, 0.23))
	_build_floor(layout, floor_body, floor_material)
	_build_walls(layout, wall_body, wall_material)
	for room: Rect2i in layout.rooms:
		var center: Vector2i = room.get_center()
		var torch: Node3D = TORCH_SCENE.instantiate()
		torch.position = Vector3(center.x * CELL_SIZE, FLOOR_TOP + 1.5, center.y * CELL_SIZE)
		parent.add_child(torch)
		var light: OmniLight3D = torch.get_node("OmniLight3D") as OmniLight3D
		var world_cell: float = CELL_SIZE * parent.global_basis.get_scale().x
		light.omni_range = maxf(3.0, maxi(room.size.x, room.size.y) * world_cell * 0.8)
	var marker: MeshInstance3D = MeshInstance3D.new()
	marker.name = "RunStart"
	var disk: CylinderMesh = CylinderMesh.new()
	disk.top_radius = 0.65
	disk.bottom_radius = 0.65
	disk.height = 0.025
	marker.mesh = disk
	marker.material_override = _material(Color(0.68, 0.52, 0.24))
	marker.position = Vector3(
			layout.start_cell.x * CELL_SIZE, FLOOR_TOP + 0.02, layout.start_cell.y * CELL_SIZE)
	parent.add_child(marker)


static func _build_floor(
		layout: DungeonLayout, body: StaticBody3D, material: Material
) -> void:
	for y: int in range(layout.bounds.position.y, layout.bounds.end.y):
		var x: int = layout.bounds.position.x
		while x < layout.bounds.end.x:
			if not layout.floor_cells.has(Vector2i(x, y)):
				x += 1
				continue
			var start: int = x
			while x < layout.bounds.end.x and layout.floor_cells.has(Vector2i(x, y)):
				x += 1
			_add_box(body, Vector3((x - start) * CELL_SIZE, FLOOR_DEPTH, CELL_SIZE),
					Vector3((start + x - 1) * CELL_SIZE * 0.5,
							FLOOR_TOP - FLOOR_DEPTH * 0.5, y * CELL_SIZE), material)


static func _build_walls(
		layout: DungeonLayout, body: StaticBody3D, material: Material
) -> void:
	# Sweep both edge orientations, merging only boundaries facing the same way.
	for horizontal: bool in [true, false]:
		var across_min: int = layout.bounds.position.x if horizontal else layout.bounds.position.y
		var across_end: int = layout.bounds.end.x if horizontal else layout.bounds.end.y
		var line_min: int = layout.bounds.position.y if horizontal else layout.bounds.position.x
		var line_end: int = layout.bounds.end.y if horizontal else layout.bounds.end.x
		for line: int in range(line_min, line_end + 1):
			var across: int = across_min
			while across < across_end:
				var side: int = _boundary_side(layout, across, line, horizontal)
				if side == 0:
					across += 1
					continue
				var start: int = across
				while across < across_end and _boundary_side(layout, across, line, horizontal) == side:
					across += 1
				var length: float = (across - start) * CELL_SIZE + WALL_THICKNESS
				var midpoint: float = (start + across - 1) * CELL_SIZE * 0.5
				# Keep wall thickness outside the floor footprint.
				var boundary: float = (line - 0.5) * CELL_SIZE + side * WALL_THICKNESS * 0.5
				var center: Vector3 = Vector3(midpoint, FLOOR_TOP + WALL_HEIGHT * 0.5, boundary)
				var size: Vector3 = Vector3(length, WALL_HEIGHT, WALL_THICKNESS)
				if not horizontal:
					center = Vector3(boundary, center.y, midpoint)
					size = Vector3(WALL_THICKNESS, WALL_HEIGHT, length)
				_add_box(body, size, center, material)


static func _boundary_side(
		layout: DungeonLayout, across: int, line: int, horizontal: bool
) -> int:
	var cell: Vector2i = Vector2i(across, line) if horizontal else Vector2i(line, across)
	var step: Vector2i = Vector2i.DOWN if horizontal else Vector2i.RIGHT
	var before: bool = layout.floor_cells.has(cell - step)
	var after: bool = layout.floor_cells.has(cell)
	if before == after:
		return 0
	return 1 if before else -1


static func _body(node_name: String, layer: int, parent: Node3D) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.collision_layer = layer
	body.collision_mask = 0
	parent.add_child(body)
	return body


static func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material


static func _add_box(
		body: StaticBody3D, size: Vector3, center: Vector3, material: Material
) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	body.add_child(instance)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	body.add_child(collision)
