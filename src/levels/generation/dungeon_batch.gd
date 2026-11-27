extends Node
## Run dungeon_batch.tscn to evaluate layouts.

const SIZES: Dictionary = {
	"small": DungeonRunConfig.Size.SMALL,
	"medium": DungeonRunConfig.Size.MEDIUM,
	"large": DungeonRunConfig.Size.LARGE,
}
const PROFILES: Array[String] = ["bsp", "default", "open", "narrow"]
const COLUMNS: PackedStringArray = [
	"generator_version", "engine_version", "seed", "size", "difficulty", "profile",
	"width", "height", "min_room_size", "room_margin", "target_rooms", "room_budget",
	"cave_fraction", "initial_wall_chance", "smoothing_steps", "wall_threshold",
	"populate", "min_enemies_per_room", "max_enemies_per_room", "chest_room_fraction",
	"population_usec", "enemy_count", "chest_count",
	"generation_usec", "accepted", "error", "raw_connected", "raw_reachable_fraction",
	"protected_reachable", "final_connected", "raw_floor_cells", "floor_cells", "removed_cells",
	"room_count", "corridor_count", "dead_ends", "branch_rooms", "mean_degree",
	"graph_diameter", "mean_room_path", "cave_rooms", "cave_open_fraction", "cave_mean_clearance",
]

var _first_seed: int = 0
var _count: int = 100
var _sizes: PackedStringArray = ["small", "medium", "large"]
var _profiles: PackedStringArray = ["bsp", "default", "open", "narrow"]
var _output: String = "user://dungeon_metrics.csv"
var _overwrite: bool = false
var _help: bool = false

@onready var generator: DungeonGenerator = $Generator
@onready var population_planner: DungeonPopulation = $PopulationPlanner


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _parse_arguments():
		_usage()
		get_tree().quit(2)
		return
	if _help:
		_usage()
		get_tree().quit(0)
		return
	if FileAccess.file_exists(_output) and not _overwrite:
		push_error("CSV already exists. Choose a new --output or pass --overwrite.")
		get_tree().quit(2)
		return
	var file: FileAccess = FileAccess.open(_output, FileAccess.WRITE)
	if file == null:
		push_error("Cannot open CSV: %s (%s)" % [_output, error_string(FileAccess.get_open_error())])
		get_tree().quit(2)
		return
	file.store_csv_line(COLUMNS)
	var rejected: int = 0
	var rows: int = 0
	for size_name: String in _sizes:
		for profile: String in _profiles:
			var settings: DungeonGenerationSettings = DungeonGenerationSettings.for_profile(profile)
			for offset: int in range(_count):
				var run: DungeonRunConfig = DungeonRunConfig.new()
				run.size = SIZES[size_name]
				run.run_seed = _first_seed + offset
				var layout: DungeonLayout = generator.generate(run, settings, population_planner)
				if not layout.accepted:
					rejected += 1
				_write_row(file, run, settings, profile, layout)
				rows += 1
			print("[DungeonBatch] %s / %s finished (%d seeds)" % [size_name, profile, _count])
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_error("CSV write failed: %s" % error_string(write_error))
		get_tree().quit(2)
		return
	print("[DungeonBatch] %d rows, %d rejected: %s" % [
		rows, rejected, ProjectSettings.globalize_path(_output)])
	get_tree().quit(1 if rejected > 0 else 0)


func _write_row(
		file: FileAccess, run: DungeonRunConfig, settings: DungeonGenerationSettings,
		profile: String, layout: DungeonLayout
) -> void:
	var values: Dictionary = layout.metrics.duplicate()
	values.merge({
		"generator_version": DungeonLayout.GENERATOR_VERSION,
		"engine_version": Engine.get_version_info()["string"],
		"seed": run.run_seed, "size": DungeonRunConfig.size_name(run.size),
		"difficulty": DungeonRunConfig.difficulty_name(run.difficulty), "profile": profile,
		"width": layout.bounds.size.x, "height": layout.bounds.size.y,
		"min_room_size": settings.min_room_size, "room_margin": settings.room_margin,
		"target_rooms": settings.target_rooms,
		"cave_fraction": settings.cave_fraction, "initial_wall_chance": settings.initial_wall_chance,
		"smoothing_steps": settings.smoothing_steps, "wall_threshold": settings.wall_threshold,
		"populate": settings.populate,
		"min_enemies_per_room": settings.min_enemies_per_room,
		"max_enemies_per_room": settings.max_enemies_per_room,
		"chest_room_fraction": settings.chest_room_fraction,
		"accepted": layout.accepted, "error": layout.error,
	}, true)
	var row: PackedStringArray = []
	for column: String in COLUMNS:
		row.append(str(values.get(column, "")))
	file.store_csv_line(row)


func _parse_arguments() -> bool:
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--help":
			_help = true
			continue
		if argument == "--overwrite":
			_overwrite = true
			continue
		var parts: PackedStringArray = argument.split("=", true, 1)
		if parts.size() != 2 or parts[1].is_empty():
			push_error("Expected --name=value, got: %s" % argument)
			return false
		match parts[0]:
			"--first-seed", "--count":
				if not parts[1].is_valid_int():
					return false
				if parts[0] == "--first-seed":
					_first_seed = parts[1].to_int()
				else:
					_count = parts[1].to_int()
			"--sizes":
				_sizes = parts[1].split(",")
			"--profiles":
				_profiles = parts[1].split(",")
			"--output":
				_output = parts[1]
			_:
				push_error("Unknown argument: %s" % parts[0])
				return false
	return _validate_arguments()


func _validate_arguments() -> bool:
	if _count <= 0 or _first_seed > 9223372036854775807 - (_count - 1):
		push_error("Count must be positive and the seed range must fit a signed 64-bit integer.")
		return false
	for size_name: String in _sizes:
		if not SIZES.has(size_name):
			push_error("Unknown size: %s" % size_name)
			return false
	for profile: String in _profiles:
		if not PROFILES.has(profile):
			push_error("Unknown profile: %s" % profile)
			return false
	return true


func _usage() -> void:
	print("Dungeon batch arguments (after --):")
	print("  --first-seed=0 --count=100 --sizes=small,medium,large")
	print("  --profiles=bsp,default,open,narrow --output=user://dungeon_metrics.csv")
	print("  --overwrite  Replace an existing CSV. --help  Show this usage.")
