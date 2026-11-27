class_name DungeonTileGrid
extends Resource

var _host: Node3D
var _cell_size: float
var _walkable: Dictionary[Vector2i, bool]
## A cell stays blocked until all its occupants are removed.
var _blocked: Dictionary = {}

const _NEIGHBOURS: Array[Vector2i] = [
	Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP,
]


func _init(host: Node3D = null, cell_size: float = 1.0,
		floor_cells: Dictionary[Vector2i, bool] = {}) -> void:
	assert(cell_size > 0.0)
	_host = host
	_cell_size = cell_size
	_walkable = floor_cells.duplicate()


func world_to_cell(world_pos: Vector3) -> Vector2i:
	var local: Vector3 = _host.to_local(world_pos) / _cell_size
	return Vector2i(roundi(local.x), roundi(local.z))


func has_floor(cell: Vector2i) -> bool:
	return _walkable.has(cell)


func is_walkable(cell: Vector2i) -> bool:
	return _walkable.has(cell) and not _blocked.has(cell)


func is_blocked(cell: Vector2i) -> bool:
	return _blocked.has(cell)


func block_cell(cell: Vector2i, occupant: Node) -> void:
	var source_id: int = occupant.get_instance_id()
	var holders: Dictionary = _blocked.get(cell, {})
	holders[source_id] = true
	_blocked[cell] = holders
	var release: Callable = clear_blocked_by.bind(source_id)
	if not occupant.tree_exiting.is_connected(release):
		occupant.tree_exiting.connect(release, CONNECT_ONE_SHOT)


func clear_blocked_by(source_id: int) -> void:
	for cell: Vector2i in _blocked.keys():
		var holders: Dictionary = _blocked[cell]
		holders.erase(source_id)
		if holders.is_empty():
			_blocked.erase(cell)


static func flood_fill(
		grid: DungeonTileGrid,
		from_cell: Vector2i,
		extra_blocked: Dictionary = {}
) -> Dictionary:
	var reached: Dictionary = {}
	if not grid.is_walkable(from_cell) or extra_blocked.has(from_cell):
		return reached
	var queue: Array[Vector2i] = [from_cell]
	reached[from_cell] = true
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for step: Vector2i in _NEIGHBOURS:
			var next: Vector2i = cell + step
			if reached.has(next) or extra_blocked.has(next):
				continue
			if not grid.is_walkable(next):
				continue
			reached[next] = true
			queue.append(next)
	return reached
