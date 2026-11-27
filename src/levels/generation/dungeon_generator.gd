class_name DungeonGenerator
extends Node
## BSP connects rooms. Cellular automata reshape interiors and preserve anchors.

## The scene assigns a resource so exports can discover its script.
@export var result: DungeonLayout


class Partition:
	extends RefCounted
	var rect: Rect2i
	var first: Partition
	var second: Partition
	var room_id: int = -1


func generate(
		run: DungeonRunConfig,
		settings: DungeonGenerationSettings = null,
		population_planner: DungeonPopulation = null,
		include_boss_room: bool = false
) -> DungeonLayout:
	var started: int = Time.get_ticks_usec()
	var layout: DungeonLayout = DungeonLayout.new()
	result = layout
	layout.run_seed = run.run_seed
	layout.bounds = Rect2i(Vector2i.ZERO, run.grid_size())
	if settings == null:
		settings = DungeonGenerationSettings.new()
	layout.error = settings.validation_error(layout.bounds.size)
	if not layout.error.is_empty():
		return layout
	# Reset the RNG so replay ignores previous draws.
	run.rng.seed = run.run_seed
	var target: int = settings.target_rooms
	if target == 0:
		var budget: Vector2i = run.room_count_range()
		target = run.rng.randi_range(budget.x, budget.y)
	var root: Partition = _partition(layout.bounds, target, settings, run.rng)
	_place_rooms(root, layout, settings, run.rng)
	_choose_start(layout)
	_connect(root, layout, run.rng)
	_protect_anchors(layout)
	_shape_caves(layout, settings, run.rng)
	# Only gameplay adds a boss arena.
	if include_boss_room:
		_add_boss_room(layout, settings)
	layout.validate_and_repair()
	_record_metrics(layout)
	layout.metrics["target_rooms"] = settings.target_rooms
	layout.metrics["room_budget"] = target + int(include_boss_room)
	layout.metrics["generation_usec"] = Time.get_ticks_usec() - started
	var population_started: int = Time.get_ticks_usec()
	if layout.accepted and settings.populate:
		# Standalone callers can generate without a scene-owned planner.
		var owns_planner: bool = population_planner == null
		if owns_planner:
			population_planner = DungeonPopulation.new()
		population_planner.populate(layout, run, settings)
		if owns_planner:
			population_planner.free()
	layout.metrics["population_usec"] = Time.get_ticks_usec() - population_started
	layout.metrics["enemy_count"] = layout.enemy_spawns.size()
	layout.metrics["chest_count"] = layout.chest_spawns.size()
	return layout


static func _add_boss_room(layout: DungeonLayout, settings: DungeonGenerationSettings) -> void:
	var approach_room: int = 0
	for index: int in range(1, layout.rooms.size()):
		if layout.rooms[index].end.x > layout.rooms[approach_room].end.x:
			approach_room = index
	var anchor: Vector2i = layout.rooms[approach_room].get_center()
	var margin: int = maxi(1, settings.room_margin)
	var extent: int = maxi(9, settings.min_room_size)
	var arena: Rect2i = Rect2i(
		Vector2i(layout.bounds.end.x + margin + 2, anchor.y - extent / 2), Vector2i(extent, extent))
	layout.boss_room = layout.rooms.size()
	layout.boss_cell = arena.get_center()
	layout.boss_gate_cell = Vector2i(arena.position.x - 1, anchor.y)
	layout.rooms.append(arena)
	layout.partitions.append(arena.grow(margin))
	layout.connections.append(Vector2i(approach_room, layout.boss_room))
	layout.bounds = layout.bounds.merge(arena.grow(margin))
	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			layout.floor_cells[Vector2i(x, y)] = true
	_carve_line(anchor, layout.boss_cell, layout)


static func _partition(
		bounds: Rect2i, target: int, settings: DungeonGenerationSettings,
		rng: RandomNumberGenerator
) -> Partition:
	var root: Partition = Partition.new()
	root.rect = bounds
	var leaves: Array[Partition] = [root]
	var minimum: int = settings.min_room_size + 2 * settings.room_margin
	while leaves.size() < target:
		var chosen: Partition = null
		for leaf: Partition in leaves:
			if leaf.rect.size.x < minimum * 2 and leaf.rect.size.y < minimum * 2:
				continue
			if chosen == null or leaf.rect.get_area() > chosen.rect.get_area():
				chosen = leaf
		if chosen == null:
			break
		var size: Vector2i = chosen.rect.size
		var split_x: bool = size.x >= size.y
		if size.x == size.y:
			split_x = rng.randi_range(0, 1) == 0
		var axis: int = 0 if split_x else 1
		var extent: int = size[axis]
		var cut: int = rng.randi_range(
				maxi(minimum, floori(extent * 0.4)),
				mini(extent - minimum, ceili(extent * 0.6)))
		chosen.first = Partition.new()
		chosen.second = Partition.new()
		var cut_offset: Vector2i = Vector2i.ZERO
		cut_offset[axis] = cut
		var first_size: Vector2i = size
		first_size[axis] = cut
		chosen.first.rect = Rect2i(chosen.rect.position, first_size)
		chosen.second.rect = Rect2i(chosen.rect.position + cut_offset, size - cut_offset)
		leaves.erase(chosen)
		leaves.append(chosen.first)
		leaves.append(chosen.second)
	return root


static func _place_rooms(
		partition: Partition, layout: DungeonLayout,
		settings: DungeonGenerationSettings, rng: RandomNumberGenerator
) -> void:
	if partition.first != null:
		_place_rooms(partition.first, layout, settings, rng)
		_place_rooms(partition.second, layout, settings, rng)
		return
	var inner: Rect2i = partition.rect.grow(-settings.room_margin)
	var size: Vector2i = Vector2i(
			rng.randi_range(maxi(settings.min_room_size, ceili(inner.size.x * 0.65)), inner.size.x),
			rng.randi_range(maxi(settings.min_room_size, ceili(inner.size.y * 0.65)), inner.size.y))
	var offset: Vector2i = Vector2i(
			rng.randi_range(0, inner.size.x - size.x), rng.randi_range(0, inner.size.y - size.y))
	var room: Rect2i = Rect2i(inner.position + offset, size)
	partition.room_id = layout.rooms.size()
	layout.partitions.append(partition.rect)
	layout.rooms.append(room)
	for y: int in range(room.position.y, room.end.y):
		for x: int in range(room.position.x, room.end.x):
			layout.floor_cells[Vector2i(x, y)] = true


static func _choose_start(layout: DungeonLayout) -> void:
	# Stable ties use the room order.
	for index: int in range(1, layout.rooms.size()):
		if layout.partitions[index].position.x < layout.partitions[layout.start_room].position.x:
			layout.start_room = index
	layout.start_cell = layout.rooms[layout.start_room].get_center()


## Return one room from the connected subtree.
static func _connect(
		partition: Partition, layout: DungeonLayout, rng: RandomNumberGenerator
) -> int:
	if partition.first == null:
		return partition.room_id
	var first: int = _connect(partition.first, layout, rng)
	var second: int = _connect(partition.second, layout, rng)
	layout.connections.append(Vector2i(first, second))
	var from: Vector2i = layout.rooms[first].get_center()
	var to: Vector2i = layout.rooms[second].get_center()
	var bend: Vector2i = Vector2i(to.x, from.y)
	if rng.randi_range(0, 1) == 1:
		bend = Vector2i(from.x, to.y)
	_carve_line(from, bend, layout)
	_carve_line(bend, to, layout)
	return first if rng.randi_range(0, 1) == 0 else second


static func _carve_line(from: Vector2i, to: Vector2i, layout: DungeonLayout) -> void:
	var step: Vector2i = (to - from).sign()
	var cell: Vector2i = from
	while true:
		layout.floor_cells[cell] = true
		layout.corridor_cells[cell] = true
		layout.protected_cells[cell] = true
		if cell == to:
			break
		cell += step


static func _protect_anchors(layout: DungeonLayout) -> void:
	for room: Rect2i in layout.rooms:
		layout.protected_cells[room.get_center()] = true
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			layout.protected_cells[layout.start_cell + Vector2i(x, y)] = true


static func _shape_caves(
		layout: DungeonLayout, settings: DungeonGenerationSettings, rng: RandomNumberGenerator
) -> void:
	# Choose caves before drawing noise so profiles use the same regions.
	for index: int in range(layout.rooms.size()):
		if index != layout.start_room and rng.randf() < settings.cave_fraction:
			layout.cave_rooms.append(index)
	for index: int in layout.cave_rooms:
		var room: Rect2i = layout.rooms[index]
		var floor_mask: Dictionary[Vector2i, bool] = {}
		for y: int in range(room.position.y, room.end.y):
			for x: int in range(room.position.x, room.end.x):
				var cell: Vector2i = Vector2i(x, y)
				var open: bool = rng.randf() >= settings.initial_wall_chance
				if open or layout.protected_cells.has(cell):
					floor_mask[cell] = true
		for iteration: int in range(settings.smoothing_steps):
			var next: Dictionary[Vector2i, bool] = {}
			for y: int in range(room.position.y, room.end.y):
				for x: int in range(room.position.x, room.end.x):
					var cell: Vector2i = Vector2i(x, y)
					var walls: int = 0
					for dy: int in range(-1, 2):
						for dx: int in range(-1, 2):
							if dx == 0 and dy == 0:
								continue
							if not floor_mask.has(cell + Vector2i(dx, dy)):
								walls += 1
					if walls < settings.wall_threshold or layout.protected_cells.has(cell):
						next[cell] = true
			floor_mask = next
		for y: int in range(room.position.y, room.end.y):
			for x: int in range(room.position.x, room.end.x):
				var cell: Vector2i = Vector2i(x, y)
				if floor_mask.has(cell):
					layout.floor_cells[cell] = true
				else:
					layout.floor_cells.erase(cell)


static func _record_metrics(layout: DungeonLayout) -> void:
	var count: int = layout.rooms.size()
	var degrees: Array[int] = []
	degrees.resize(count)
	degrees.fill(0)
	var distances: Array[PackedInt32Array] = []
	for i: int in range(count):
		var row: PackedInt32Array = PackedInt32Array()
		row.resize(count)
		row.fill(count + 1)
		row[i] = 0
		distances.append(row)
	for edge: Vector2i in layout.connections:
		degrees[edge.x] += 1
		degrees[edge.y] += 1
		distances[edge.x][edge.y] = 1
		distances[edge.y][edge.x] = 1
	# Floyd–Warshall over rooms and corridors.
	for k: int in range(count):
		for i: int in range(count):
			for j: int in range(count):
				distances[i][j] = mini(distances[i][j], distances[i][k] + distances[k][j])
	var diameter: int = 0
	var path_sum: int = 0
	var dead_ends: int = 0
	var branches: int = 0
	for i: int in range(count):
		if degrees[i] == 1:
			dead_ends += 1
		if degrees[i] >= 3:
			branches += 1
		for j: int in range(i + 1, count):
			diameter = maxi(diameter, distances[i][j])
			path_sum += distances[i][j]
	var cave_area: int = 0
	var cave_floor: int = 0
	var clearance_sum: float = 0.0
	for index: int in layout.cave_rooms:
		var room: Rect2i = layout.rooms[index]
		cave_area += room.get_area()
		for y: int in range(room.position.y, room.end.y):
			for x: int in range(room.position.x, room.end.x):
				var cell: Vector2i = Vector2i(x, y)
				if layout.floor_cells.has(cell):
					cave_floor += 1
					clearance_sum += _cave_clearance(cell, room, layout.floor_cells)
	var room_pairs: float = float(count * (count - 1)) / 2.0
	layout.metrics.merge({
		"room_count": count, "corridor_count": layout.connections.size(),
		"floor_cells": layout.floor_cells.size(), "removed_cells": layout.removed_cells.size(),
		"dead_ends": dead_ends, "branch_rooms": branches,
		"mean_degree": 2.0 * layout.connections.size() / maxi(1, count),
		"graph_diameter": diameter,
		"mean_room_path": float(path_sum) / maxf(1.0, room_pairs),
		"cave_rooms": layout.cave_rooms.size(),
		"cave_open_fraction": float(cave_floor) / maxi(1, cave_area),
		"cave_mean_clearance": clearance_sum / maxi(1, cave_floor),
	}, true)


## Half-width of the largest square of cave floor centered on the cell.
static func _cave_clearance(cell: Vector2i, room: Rect2i, floor_cells: Dictionary) -> float:
	var radius: int = 1
	while true:
		for offset: int in range(-radius, radius + 1):
			for point: Vector2i in [
				cell + Vector2i(offset, -radius), cell + Vector2i(offset, radius),
				cell + Vector2i(-radius, offset), cell + Vector2i(radius, offset),
			]:
				if not room.has_point(point) or not floor_cells.has(point):
					return float(radius) - 0.5
		radius += 1
	return 0.0
