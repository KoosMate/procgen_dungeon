class_name DungeonPopulation
extends Node
## Plans content on the repaired floor without loading enemy or chest scenes.

const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
## Keep initial enemies outside the warrior's detection range.
const START_CLEARANCE: int = 5
const NORMAL_ENEMIES: Array[String] = ["rogue", "rogue", "warrior", "mage"]
const HARD_ENEMIES: Array[String] = ["rogue", "warrior", "warrior", "mage", "necromancer"]


func populate(
		layout: DungeonLayout, run: DungeonRunConfig, settings: DungeonGenerationSettings
) -> void:
	assert(layout.accepted)
	layout.enemy_spawns.clear()
	layout.chest_spawns.clear()
	layout.chest_cells.clear()
	var reserved: Dictionary[Vector2i, bool] = {}
	_place_chests(layout, run, settings, reserved)
	_place_enemies(layout, run, settings, reserved)


static func _place_chests(
		layout: DungeonLayout, run: DungeonRunConfig, settings: DungeonGenerationSettings,
		reserved: Dictionary[Vector2i, bool]
) -> void:
	if settings.chest_room_fraction <= 0.0:
		return
	var rooms: Array[int] = []
	for index: int in range(layout.rooms.size()):
		if index != layout.start_room and index != layout.boss_room:
			rooms.append(index)
	_shuffle(rooms, run.rng)
	var target: int = ceili(rooms.size() * settings.chest_room_fraction)
	var grid: DungeonTileGrid = layout.make_grid()
	for room_id: int in rooms:
		if layout.chest_spawns.size() >= target:
			break
		var candidates: Array[Vector2i] = _room_floor(layout, room_id)
		_shuffle(candidates, run.rng)
		for cell: Vector2i in candidates:
			if layout.protected_cells.has(cell) or reserved.has(cell):
				continue
			var facing: Vector2i = _chest_facing(cell, layout, reserved, run.rng)
			if facing == Vector2i.ZERO:
				continue
			var blocked: Dictionary = layout.chest_cells.duplicate()
			blocked[cell] = true
			var reached: Dictionary = DungeonTileGrid.flood_fill(grid, layout.start_cell, blocked)
			if reached.size() != layout.floor_cells.size() - blocked.size():
				continue
			layout.chest_cells[cell] = true
			layout.chest_spawns.append({
				"cell": cell, "room": room_id, "facing": facing,
				"coin_count": run.rng.randi_range(3, 6),
				"coin_value": run.chest_gold_per_coin(),
				"materials": run.roll_chest_materials(),
			})
			# Leave the approach and coin landing area free of initial occupants.
			_reserve_near(cell, reserved)
			reserved[cell + facing] = true
			break


static func _chest_facing(
		cell: Vector2i, layout: DungeonLayout, reserved: Dictionary,
		rng: RandomNumberGenerator
) -> Vector2i:
	var directions: Array[Vector2i] = DIRECTIONS.duplicate()
	_shuffle(directions, rng)
	for direction: Vector2i in directions:
		var front: Vector2i = cell + direction
		if layout.floor_cells.has(front) and not reserved.has(front):
			return direction
	return Vector2i.ZERO


static func _place_enemies(
		layout: DungeonLayout, run: DungeonRunConfig, settings: DungeonGenerationSettings,
		reserved: Dictionary[Vector2i, bool]
) -> void:
	if settings.max_enemies_per_room == 0:
		return
	var difficulty_bonus: int = run.enemy_budget_bonus()
	var pool: Array[String] = NORMAL_ENEMIES
	if run.difficulty != DungeonRunConfig.Difficulty.NORMAL:
		pool = HARD_ENEMIES
	for room_id: int in range(layout.rooms.size()):
		if room_id == layout.start_room or room_id == layout.boss_room:
			continue
		var candidates: Array[Vector2i] = _room_floor(layout, room_id)
		_shuffle(candidates, run.rng)
		var budget: int = run.rng.randi_range(
				settings.min_enemies_per_room + difficulty_bonus,
				settings.max_enemies_per_room + difficulty_bonus)
		var placed: int = 0
		for cell: Vector2i in candidates:
			if placed >= budget:
				break
			if reserved.has(cell) or layout.corridor_cells.has(cell):
				continue
			if (cell - layout.start_cell).length_squared() < START_CLEARANCE * START_CLEARANCE:
				continue
			layout.enemy_spawns.append({
				"cell": cell, "room": room_id,
				"kind": pool[run.rng.randi_range(0, pool.size() - 1)],
				"yaw": run.rng.randf_range(-PI, PI),
			})
			_reserve_near(cell, reserved)
			placed += 1


static func _room_floor(layout: DungeonLayout, room_id: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var room: Rect2i = layout.rooms[room_id]
	for y: int in range(room.position.y, room.end.y):
		for x: int in range(room.position.x, room.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if layout.floor_cells.has(cell):
				cells.append(cell)
	return cells


static func _reserve_near(cell: Vector2i, reserved: Dictionary[Vector2i, bool]) -> void:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			reserved[cell + Vector2i(x, y)] = true


## Shuffle with the run RNG instead of the global RNG.
static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var value: Variant = values[index]
		values[index] = values[other]
		values[other] = value
