class_name DungeonGenerationSettings
extends Resource
## Shared generation settings. Distances are in cells.

## Zero uses the selected run size's room budget.
@export_range(0, 64, 1) var target_rooms: int = 0
@export_range(3, 16, 1) var min_room_size: int = 3
@export_range(1, 4, 1) var room_margin: int = 1
@export_range(0.0, 1.0, 0.05) var cave_fraction: float = 0.5
@export_range(0.0, 1.0, 0.05) var initial_wall_chance: float = 0.4
@export_range(0, 8, 1) var smoothing_steps: int = 3
@export_range(1, 8, 1) var wall_threshold: int = 5

@export_group("Population")
@export var populate: bool = true
@export_range(0, 8, 1) var min_enemies_per_room: int = 1
@export_range(0, 8, 1) var max_enemies_per_room: int = 3
## Target fraction of eligible rooms with a chest.
@export_range(0.0, 1.0, 0.05) var chest_room_fraction: float = 0.4


func validation_error(bounds: Vector2i) -> String:
	if min_room_size < 3 or room_margin < 1 or target_rooms < 0:
		return "Room size must be at least 3, margin at least 1, and target nonnegative."
	var minimum_leaf: int = min_room_size + 2 * room_margin
	if bounds.x < minimum_leaf or bounds.y < minimum_leaf:
		return "Dungeon bounds cannot hold a room and its margins."
	if not is_finite(cave_fraction) or cave_fraction < 0.0 or cave_fraction > 1.0:
		return "Cave fraction must be between 0 and 1."
	if not is_finite(initial_wall_chance) or initial_wall_chance < 0.0 or initial_wall_chance > 1.0:
		return "Initial wall chance must be between 0 and 1."
	if smoothing_steps < 0 or smoothing_steps > 8 or wall_threshold < 1 or wall_threshold > 8:
		return "CA requires 0 to 8 steps and a wall threshold from 1 to 8."
	return _population_error()


func _population_error() -> String:
	if min_enemies_per_room < 0 or max_enemies_per_room < min_enemies_per_room:
		return "Enemy counts must be nonnegative and maximum must be at least minimum."
	if max_enemies_per_room > 8:
		return "Maximum enemies per room must be at most 8 before difficulty bonuses."
	if not is_finite(chest_room_fraction) or chest_room_fraction < 0.0 or chest_room_fraction > 1.0:
		return "Chest room fraction must be between 0 and 1."
	return ""


static func for_profile(profile: String) -> DungeonGenerationSettings:
	var settings: DungeonGenerationSettings = DungeonGenerationSettings.new()
	match profile:
		"bsp":
			settings.cave_fraction = 0.0
		"open":
			settings.initial_wall_chance = 0.3
			settings.wall_threshold = 6
		"narrow":
			settings.initial_wall_chance = 0.5
			settings.wall_threshold = 4
	return settings
