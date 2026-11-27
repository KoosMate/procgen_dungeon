class_name DungeonLayout
extends Resource

const GENERATOR_VERSION: int = 5

@export var run_seed: int
@export var bounds: Rect2i
@export var accepted: bool = false
@export var error: String = ""
@export var metrics: Dictionary = {}
## Leaf partitions and room rectangles share the same room index.
var partitions: Array[Rect2i] = []
var rooms: Array[Rect2i] = []
var connections: Array[Vector2i] = []
var cave_rooms: Array[int] = []
var start_room: int = 0
var start_cell: Vector2i
var boss_room: int = -1
var boss_cell: Vector2i
var boss_gate_cell: Vector2i
var floor_cells: Dictionary[Vector2i, bool] = {}
var corridor_cells: Dictionary[Vector2i, bool] = {}
## Protect corridors, room centers, and the 3 × 3 start area.
var protected_cells: Dictionary[Vector2i, bool] = {}
## Keep removed pockets for diagnostics.
var removed_cells: Dictionary[Vector2i, bool] = {}
## Store seeded spawn records for runtime and headless checks.
var enemy_spawns: Array[Dictionary] = []
var chest_spawns: Array[Dictionary] = []
var chest_cells: Dictionary[Vector2i, bool] = {}


func make_grid(host: Node3D = null, cell_size: float = 1.0) -> DungeonTileGrid:
	return DungeonTileGrid.new(host, cell_size, floor_cells)


## Measure connectivity before repair. Reject unreachable anchors.
func validate_and_repair() -> void:
	accepted = false
	error = ""
	removed_cells.clear()
	var grid: DungeonTileGrid = make_grid()
	var reached: Dictionary = DungeonTileGrid.flood_fill(grid, start_cell)
	metrics["raw_floor_cells"] = floor_cells.size()
	metrics["raw_connected"] = not reached.is_empty() and reached.size() == floor_cells.size()
	metrics["raw_reachable_fraction"] = float(reached.size()) / maxi(1, floor_cells.size())
	metrics["protected_reachable"] = true
	metrics["final_connected"] = false
	for cell: Vector2i in protected_cells:
		if not reached.has(cell):
			metrics["protected_reachable"] = false
			error = "A protected corridor or room anchor is unreachable."
			return
	if reached.is_empty():
		error = "The starting cell has no reachable floor."
		return
	for cell: Vector2i in floor_cells.keys():
		if not reached.has(cell):
			removed_cells[cell] = true
			floor_cells.erase(cell)
	grid = make_grid()
	reached = DungeonTileGrid.flood_fill(grid, start_cell)
	accepted = reached.size() == floor_cells.size() and not reached.is_empty()
	metrics["final_connected"] = accepted
	if not accepted:
		error = "Floor connectivity failed after pocket removal."
