@tool
extends EditorScript
## Run manually in the project's Godot editor. No scenes or autoload state are changed.


func _run() -> void:
	_check_repair_and_rejection()
	_check_extreme_parameters()
	_check_synchronous_ca()
	_check_profile_pairing()
	_check_runtime_grid()
	_check_geometry_footprint()
	_check_population_options()
	_check_chest_bottleneck()
	for size: DungeonRunConfig.Size in DungeonRunConfig.sizes():
		for profile: String in ["bsp", "default", "open", "narrow"]:
			for run_seed: int in range(16):
				var run: DungeonRunConfig = _config(run_seed, size)
				var settings: DungeonGenerationSettings = DungeonGenerationSettings.for_profile(profile)
				var layout: DungeonLayout = _generate(run, settings)
				_check_layout(layout, settings)
				_check_population(layout)
				var again: DungeonLayout = _generate(run, settings)
				assert(layout.floor_cells == again.floor_cells)
				assert(layout.rooms == again.rooms and layout.connections == again.connections)
				assert(layout.protected_cells == again.protected_cells)
				assert(layout.removed_cells == again.removed_cells)
				assert(layout.enemy_spawns == again.enemy_spawns)
				assert(layout.chest_spawns == again.chest_spawns)
				assert(layout.cave_rooms == again.cave_rooms and layout.start_cell == again.start_cell)
				var first_metrics: Dictionary = layout.metrics.duplicate()
				var second_metrics: Dictionary = again.metrics.duplicate()
				first_metrics.erase("generation_usec")
				second_metrics.erase("generation_usec")
				first_metrics.erase("population_usec")
				second_metrics.erase("population_usec")
				assert(first_metrics == second_metrics)
				if profile == "bsp":
					assert(layout.metrics["raw_connected"] and layout.removed_cells.is_empty())
	print("Dungeon generation checks passed: 192 layouts plus replay and edge cases.")


func _generate(
		run: DungeonRunConfig, settings: DungeonGenerationSettings = null,
		planner: DungeonPopulation = null
) -> DungeonLayout:
	var generator: DungeonGenerator = DungeonGenerator.new()
	var layout: DungeonLayout = generator.generate(run, settings, planner)
	generator.free()
	return layout


func _config(
		run_seed: int, size: DungeonRunConfig.Size = DungeonRunConfig.Size.SMALL
) -> DungeonRunConfig:
	var run: DungeonRunConfig = DungeonRunConfig.new()
	run.run_seed = run_seed
	run.size = size
	return run


func _check_layout(layout: DungeonLayout, settings: DungeonGenerationSettings) -> void:
	assert(layout.accepted, "Seed %d: %s" % [layout.run_seed, layout.error])
	assert(layout.metrics["final_connected"] and layout.metrics["protected_reachable"])
	assert(layout.rooms.size() >= 1 and layout.rooms.size() <= layout.metrics["room_budget"])
	assert(layout.connections.size() == layout.rooms.size() - 1)
	assert(layout.partitions[layout.start_room].position.x == layout.bounds.position.x)
	var grid: DungeonTileGrid = layout.make_grid()
	var reached: Dictionary = DungeonTileGrid.flood_fill(grid, layout.start_cell)
	assert(reached.size() == layout.floor_cells.size())
	for cell: Vector2i in layout.floor_cells:
		assert(layout.bounds.has_point(cell))
	for cell: Vector2i in layout.protected_cells:
		assert(reached.has(cell))
	for cell: Vector2i in layout.corridor_cells:
		assert(layout.protected_cells.has(cell))
	for cell: Vector2i in layout.removed_cells:
		assert(not layout.floor_cells.has(cell) and not layout.protected_cells.has(cell))
	for i: int in range(layout.rooms.size()):
		var room: Rect2i = layout.rooms[i]
		assert(layout.bounds.encloses(layout.partitions[i]))
		assert(layout.partitions[i].encloses(room.grow(settings.room_margin)))
		assert(room.size.x >= settings.min_room_size and room.size.y >= settings.min_room_size)
		assert(reached.has(room.get_center()))
		for j: int in range(i + 1, layout.rooms.size()):
			assert(not room.intersects(layout.rooms[j]))
			assert(not layout.partitions[i].intersects(layout.partitions[j]))


func _fixture() -> DungeonLayout:
	var layout: DungeonLayout = DungeonLayout.new()
	layout.start_cell = Vector2i.ZERO
	layout.floor_cells[Vector2i.ZERO] = true
	layout.floor_cells[Vector2i.RIGHT] = true
	layout.floor_cells[Vector2i(5, 5)] = true
	layout.protected_cells[Vector2i.ZERO] = true
	return layout


func _check_repair_and_rejection() -> void:
	var layout: DungeonLayout = _fixture()
	layout.validate_and_repair()
	assert(layout.accepted and not layout.metrics["raw_connected"])
	assert(layout.metrics["raw_floor_cells"] == 3 and layout.floor_cells.size() == 2)
	assert(layout.removed_cells.has(Vector2i(5, 5)))
	layout = _fixture()
	layout.protected_cells[Vector2i(5, 5)] = true
	layout.validate_and_repair()
	assert(not layout.accepted and not layout.metrics["protected_reachable"])
	assert(layout.floor_cells.size() == 3 and layout.removed_cells.is_empty())
	layout = _fixture()
	layout.start_cell = Vector2i(9, 9)
	layout.validate_and_repair()
	assert(not layout.accepted)
	layout = DungeonLayout.new()
	layout.validate_and_repair()
	assert(not layout.accepted)


func _check_extreme_parameters() -> void:
	var settings: DungeonGenerationSettings = DungeonGenerationSettings.new()
	settings.target_rooms = 4
	settings.cave_fraction = 0.0
	var layout: DungeonLayout = _generate(_config(-42), settings)
	_check_layout(layout, settings)
	assert(layout.rooms.size() == 4 and layout.cave_rooms.is_empty())
	settings.target_rooms = 1
	layout = _generate(_config(0), settings)
	_check_layout(layout, settings)
	assert(layout.connections.is_empty())
	settings.target_rooms = 64
	settings.cave_fraction = 1.0
	settings.initial_wall_chance = 1.0
	settings.smoothing_steps = 0
	layout = _generate(_config(1), settings)
	_check_layout(layout, settings)
	assert(layout.cave_rooms.size() == layout.rooms.size() - 1)
	for index: int in layout.cave_rooms:
		var room: Rect2i = layout.rooms[index]
		for y: int in range(room.position.y, room.end.y):
			for x: int in range(room.position.x, room.end.x):
				var cell: Vector2i = Vector2i(x, y)
				assert(layout.floor_cells.has(cell) == layout.protected_cells.has(cell))
	settings.initial_wall_chance = 0.0
	layout = _generate(_config(1), settings)
	_check_layout(layout, settings)
	assert(layout.metrics["raw_connected"])
	settings.min_room_size = 100
	layout = _generate(_config(1), settings)
	assert(not layout.accepted and not layout.error.is_empty())


func _check_profile_pairing() -> void:
	var run: DungeonRunConfig = _config(1234, DungeonRunConfig.Size.LARGE)
	var reference: DungeonLayout = _generate(run)
	for profile: String in ["open", "narrow"]:
		var layout: DungeonLayout = _generate(
				run, DungeonGenerationSettings.for_profile(profile))
		assert(reference.rooms == layout.rooms and reference.connections == layout.connections)
		assert(reference.cave_rooms == layout.cave_rooms)
		assert(reference.protected_cells == layout.protected_cells)


func _check_synchronous_ca() -> void:
	# With all floor and threshold 4, only the four corners of a 5 x 5
	# rectangle become wall after one step. Updating in place erodes its edges too.
	var layout: DungeonLayout = DungeonLayout.new()
	layout.rooms = [Rect2i(0, 0, 3, 3), Rect2i(5, 0, 5, 5)]
	for room: Rect2i in layout.rooms:
		for y: int in range(room.position.y, room.end.y):
			for x: int in range(room.position.x, room.end.x):
				layout.floor_cells[Vector2i(x, y)] = true
	layout.protected_cells[Vector2i(5, 0)] = true
	var settings: DungeonGenerationSettings = DungeonGenerationSettings.new()
	settings.cave_fraction = 1.0
	settings.initial_wall_chance = 0.0
	settings.smoothing_steps = 1
	settings.wall_threshold = 4
	var run: DungeonRunConfig = _config(77)
	run.rng.seed = run.run_seed
	DungeonGenerator._shape_caves(layout, settings, run.rng)
	# One of the corners is an attachment point and must survive.
	assert(layout.floor_cells.has(Vector2i(5, 0)))
	assert(not layout.floor_cells.has(Vector2i(9, 0)))
	assert(not layout.floor_cells.has(Vector2i(5, 4)))
	assert(not layout.floor_cells.has(Vector2i(9, 4)))
	assert(layout.floor_cells.size() == 9 + 25 - 3)
	assert(layout.floor_cells.has(Vector2i(8, 0)))
	assert(layout.floor_cells.has(Vector2i(5, 3)))


func _check_runtime_grid() -> void:
	var host: Node3D = Node3D.new()
	# A temporary editor child provides global transforms without changing a scene.
	get_editor_interface().get_base_control().add_child(host)
	host.scale = Vector3.ONE * 0.4
	host.position = Vector3(7, 0, -3)
	var layout: DungeonLayout = _generate(_config(15))
	var grid: DungeonTileGrid = layout.make_grid(host, DungeonGeometry.CELL_SIZE)
	for cell: Vector2i in layout.floor_cells:
		var world: Vector3 = DungeonPopulationSpawner._world_position(host, cell)
		assert(grid.world_to_cell(world) == cell and grid.has_floor(cell))
	for cell: Vector2i in layout.removed_cells:
		var world: Vector3 = DungeonPopulationSpawner._world_position(host, cell)
		assert(not grid.has_floor(grid.world_to_cell(world)))
	var center: Vector2i = layout.start_cell
	var chest: Node3D = Node3D.new()
	host.add_child(chest)
	grid.block_cell(center, chest)
	assert(grid.is_blocked(center) and not grid.is_walkable(center))
	assert(grid.is_walkable(center + Vector2i.RIGHT))
	var other_occupant: Node3D = Node3D.new()
	host.add_child(other_occupant)
	grid.block_cell(center, other_occupant)
	chest.free()
	assert(grid.is_blocked(center))
	other_occupant.free()
	assert(grid.is_walkable(center))
	host.free()


func _check_geometry_footprint() -> void:
	# An L-shaped floor with a hole-like missing corner must not receive one
	# room-sized collision box. Every floor cell has support, every void is empty.
	var layout: DungeonLayout = DungeonLayout.new()
	layout.bounds = Rect2i(0, 0, 3, 3)
	layout.floor_cells[Vector2i(0, 0)] = true
	layout.floor_cells[Vector2i(1, 0)] = true
	layout.floor_cells[Vector2i(0, 1)] = true
	var floor_body: StaticBody3D = StaticBody3D.new()
	var walls: StaticBody3D = StaticBody3D.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	DungeonGeometry._build_floor(layout, floor_body, material)
	DungeonGeometry._build_walls(layout, walls, material)
	for y: int in range(3):
		for x: int in range(3):
			var point: Vector3 = Vector3(x * 4.0, 1.0, y * 4.0)
			assert(_inside_boxes(floor_body, point) == layout.floor_cells.has(Vector2i(x, y)))
			if layout.floor_cells.has(Vector2i(x, y)):
				assert(not _inside_boxes(walls, point + Vector3.UP))
	# An internal shared edge stays open; an exposed edge is enclosed.
	assert(not _inside_boxes(walls, Vector3(2.0, 2.0, 0.0)))
	assert(_inside_boxes(walls, Vector3(-2.1, 2.0, 0.0)))
	for body: StaticBody3D in [floor_body, walls]:
		var children: Array[Node] = body.get_children()
		for index: int in range(0, children.size(), 2):
			var visual: MeshInstance3D = children[index] as MeshInstance3D
			var collision: CollisionShape3D = children[index + 1] as CollisionShape3D
			assert(visual.position == collision.position)
			assert((visual.mesh as BoxMesh).size == (collision.shape as BoxShape3D).size)
		body.free()


func _inside_boxes(body: StaticBody3D, point: Vector3) -> bool:
	for child: Node in body.get_children():
		var collision: CollisionShape3D = child as CollisionShape3D
		if collision != null:
			var half: Vector3 = (collision.shape as BoxShape3D).size * 0.5
			if AABB(collision.position - half, half * 2.0).has_point(point):
				return true
	return false


func _check_population(layout: DungeonLayout) -> void:
	var grid: DungeonTileGrid = layout.make_grid()
	var reached: Dictionary = DungeonTileGrid.flood_fill(
			grid, layout.start_cell, layout.chest_cells)
	assert(reached.size() == layout.floor_cells.size() - layout.chest_cells.size())
	var occupied: Array[Vector2i] = []
	for spawn: Dictionary in layout.chest_spawns:
		var cell: Vector2i = spawn["cell"]
		var room_id: int = spawn["room"]
		assert(room_id != layout.start_room and layout.rooms[room_id].has_point(cell))
		assert(layout.floor_cells.has(cell) and not layout.protected_cells.has(cell))
		assert(layout.chest_cells.has(cell))
		assert(reached.has(cell + Vector2i(spawn["facing"])))
		occupied.append(cell)
	assert(occupied.size() == layout.chest_cells.size())
	for spawn: Dictionary in layout.enemy_spawns:
		var cell: Vector2i = spawn["cell"]
		var room_id: int = spawn["room"]
		assert(room_id != layout.start_room and layout.rooms[room_id].has_point(cell))
		assert(reached.has(cell) and not layout.corridor_cells.has(cell))
		assert((cell - layout.start_cell).length() >= DungeonPopulation.START_CLEARANCE)
		assert(DungeonPopulationSpawner.ENEMY_SCENES.has(spawn["kind"]))
		occupied.append(cell)
	for i: int in range(occupied.size()):
		for j: int in range(i + 1, occupied.size()):
			var offset: Vector2i = (occupied[i] - occupied[j]).abs()
			assert(maxi(offset.x, offset.y) >= 2)


func _check_population_options() -> void:
	var settings: DungeonGenerationSettings = DungeonGenerationSettings.for_profile("bsp")
	settings.target_rooms = 4
	var run: DungeonRunConfig = _config(42, DungeonRunConfig.Size.LARGE)
	var baseline: DungeonLayout = _generate(run, settings)
	var planner: DungeonPopulation = DungeonPopulation.new()
	var with_component: DungeonLayout = _generate(run, settings, planner)
	assert(is_instance_valid(planner))
	assert(with_component.enemy_spawns == baseline.enemy_spawns)
	assert(with_component.chest_spawns == baseline.chest_spawns)
	planner.free()
	_check_population(baseline)
	assert(not baseline.enemy_spawns.is_empty() and not baseline.chest_spawns.is_empty())
	settings.populate = false
	var empty: DungeonLayout = _generate(run, settings)
	assert(empty.enemy_spawns.is_empty() and empty.chest_spawns.is_empty())
	assert(empty.floor_cells == baseline.floor_cells and empty.rooms == baseline.rooms)
	settings.populate = true
	for difficulty: DungeonRunConfig.Difficulty in DungeonRunConfig.difficulties():
		run.difficulty = difficulty
		var layout: DungeonLayout = _generate(run, settings)
		_check_population(layout)
		assert(layout.floor_cells == baseline.floor_cells)
	settings.min_enemies_per_room = 0
	settings.max_enemies_per_room = 0
	settings.chest_room_fraction = 0.0
	empty = _generate(run, settings)
	assert(empty.enemy_spawns.is_empty() and empty.chest_spawns.is_empty())
	settings.target_rooms = 1
	settings.min_enemies_per_room = 1
	settings.max_enemies_per_room = 3
	settings.chest_room_fraction = 1.0
	empty = _generate(run, settings)
	assert(empty.enemy_spawns.is_empty() and empty.chest_spawns.is_empty())
	settings.min_enemies_per_room = 4
	assert(not _generate(run, settings).accepted)


func _check_chest_bottleneck() -> void:
	# Every cell in the second room is a bridge to the far endpoint. No chest
	# may occupy it even though its front has floor and it is not protected.
	var layout: DungeonLayout = DungeonLayout.new()
	layout.rooms = [Rect2i(0, 0, 1, 1), Rect2i(1, 0, 4, 1)]
	layout.start_cell = Vector2i.ZERO
	for x: int in range(6):
		layout.floor_cells[Vector2i(x, 0)] = true
	layout.validate_and_repair()
	assert(layout.accepted)
	var settings: DungeonGenerationSettings = DungeonGenerationSettings.new()
	settings.min_enemies_per_room = 0
	settings.max_enemies_per_room = 0
	settings.chest_room_fraction = 1.0
	var run: DungeonRunConfig = _config(13)
	run.rng.seed = run.run_seed
	var planner: DungeonPopulation = DungeonPopulation.new()
	planner.populate(layout, run, settings)
	planner.free()
	assert(layout.chest_spawns.is_empty())
