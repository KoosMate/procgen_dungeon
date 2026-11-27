extends Node3D
@export var generation_settings: DungeonGenerationSettings
@export var run_config: DungeonRunConfig
## Show the layout and removed pockets in debug builds.
@export var show_debug_layout: bool = false

const RUN_PROGRESS_SCRIPT: Script = preload("res://src/levels/dungeon_run_progress.gd")

var layout: DungeonLayout

@onready var generator: DungeonGenerator = $Generator
@onready var geometry_builder: DungeonGeometry = $GeometryBuilder
@onready var population_planner: DungeonPopulation = $PopulationPlanner
@onready var population_spawner: DungeonPopulationSpawner = $PopulationSpawner
@onready var debug_map: DungeonDebugMap = $DebugOverlay/DebugMap


func _ready() -> void:
	if not SaveGame.load_progress() or not SaveGame.begin_dungeon():
		_show_failure("Progress could not be loaded or saved.\nUse the pause menu to return to the main menu.")
		return
	run_config = DungeonRunConfig.consume_pending()
	layout = generator.generate(run_config, generation_settings, population_planner, true)
	if not layout.accepted:
		_show_failure()
		return
	geometry_builder.build(layout, $Rooms)
	var grid: DungeonTileGrid = layout.make_grid(self, DungeonGeometry.CELL_SIZE)
	_place_player_at_start()
	var progress: Node3D = RUN_PROGRESS_SCRIPT.new()
	progress.name = "RunProgress"
	progress.set("host", self)
	progress.set("layout", layout)
	progress.set("grid", grid)
	progress.set("run", run_config)
	add_child(progress)
	population_spawner.build(layout, self, grid, run_config)
	progress.call_deferred("begin")
	print("[Dungeon] enemies=%d chests=%d population_us=%d" % [
		layout.enemy_spawns.size(), layout.chest_spawns.size(), layout.metrics["population_usec"],
	])
	print("[Dungeon] seed=%d rooms=%d caves=%d raw_connected=%s removed=%d time_us=%d" % [
		run_config.run_seed, layout.rooms.size(), layout.cave_rooms.size(),
		layout.metrics["raw_connected"], layout.removed_cells.size(),
		layout.metrics["generation_usec"],
	])
	if show_debug_layout and OS.is_debug_build():
		debug_map.display(layout)


func _place_player_at_start() -> void:
	var level: BaseLevel = get_parent() as BaseLevel
	if level != null and level.player != null:
		var spawn: Vector3 = DungeonPopulationSpawner._world_position(self, layout.start_cell)
		level.player.global_position = spawn + Vector3.UP * 0.05
		level.player.velocity = Vector3.ZERO
		level.player.reset_physics_interpolation()


func _show_failure(reason: String = "") -> void:
	if reason.is_empty():
		push_error("Dungeon seed %d rejected: %s" % [run_config.run_seed, layout.error])
		reason = "Dungeon generation failed.\nUse the pause menu to return to the main menu."
	var level: BaseLevel = get_parent() as BaseLevel
	if level != null and level.player != null:
		level.player.set_physics_process(false)
		level.player.hide()
	var overlay: CanvasLayer = CanvasLayer.new()
	add_child(overlay)
	var message: Label = Label.new()
	message.position = Vector2(32, 160)
	message.text = reason
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(message)
