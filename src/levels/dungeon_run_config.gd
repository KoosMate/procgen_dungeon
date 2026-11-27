extends Resource
class_name DungeonRunConfig
## Dungeon size, difficulty, and reproducible generation state.

enum Size { SMALL, MEDIUM, LARGE }
enum Difficulty { NORMAL, HARD, NIGHTMARE }

## The confirmed run waiting for the dungeon scene.
static var pending: DungeonRunConfig

@export var size: Size = Size.MEDIUM
@export var difficulty: Difficulty = Difficulty.NORMAL

## Combine this seed with the run settings to replay a dungeon.
var run_seed: int = 0

## All generation draws from this RNG.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

const _SIZE_GRID: Dictionary = {
	Size.SMALL: Vector2i(16, 16),
	Size.MEDIUM: Vector2i(24, 24),
	Size.LARGE: Vector2i(32, 32),
}
const _SIZE_LABELS: Dictionary = {
	Size.SMALL: "Small",
	Size.MEDIUM: "Medium",
	Size.LARGE: "Large",
}
const _ROOM_COUNT_RANGE: Dictionary = {
	Size.SMALL: Vector2i(4, 6),
	Size.MEDIUM: Vector2i(7, 11),
	Size.LARGE: Vector2i(12, 18),
}
const _DIFFICULTY_LABELS: Dictionary = {
	Difficulty.NORMAL: "Normal",
	Difficulty.HARD: "Hard",
	Difficulty.NIGHTMARE: "Nightmare",
}
const _DIFFICULTY_REWARD: Dictionary = {
	Difficulty.NORMAL: 1.0,
	Difficulty.HARD: 1.6,
	Difficulty.NIGHTMARE: 2.4,
}


## Roll once per new run, using the debug override when set.
func roll_seed() -> void:
	var forced: Variant = DevConfig.dungeon_seed_override()
	run_seed = int(forced) if forced != null else _random_seed()
	rng.seed = run_seed
	print("[DungeonRun] seed=%d size=%s difficulty=%s%s" % [
		run_seed, size_name(size), difficulty_name(difficulty),
		" (forced by dev.cfg)" if forced != null else ""])


## Use a separate RNG to leave the global sequence untouched.
static func _random_seed() -> int:
	var entropy: RandomNumberGenerator = RandomNumberGenerator.new()
	entropy.randomize()
	return entropy.randi()


## Consume the confirmed run or roll a default run for direct entry.
static func consume_pending() -> DungeonRunConfig:
	var run: DungeonRunConfig = pending
	pending = null
	if run == null:
		run = DungeonRunConfig.new()
		run.roll_seed()
	return run


static func sizes() -> Array[int]:
	return [Size.SMALL, Size.MEDIUM, Size.LARGE]


static func difficulties() -> Array[int]:
	return [Difficulty.NORMAL, Difficulty.HARD, Difficulty.NIGHTMARE]


static func size_name(value: Size) -> String:
	return _SIZE_LABELS[value]


static func difficulty_name(value: Difficulty) -> String:
	return _DIFFICULTY_LABELS[value]


func grid_size() -> Vector2i:
	return _SIZE_GRID[size]


func room_count_range() -> Vector2i:
	return _ROOM_COUNT_RANGE[size]


## Splitting may stop before the full room budget is used.
func room_estimate() -> String:
	var budget: Vector2i = room_count_range()
	return "%d-		%d rooms" % [budget.x, budget.y]


func reward_multiplier() -> float:
	return _DIFFICULTY_REWARD[difficulty]


## Roll chest contents during generation.
func roll_chest_materials() -> Dictionary[String, int]:
	var rewards: Dictionary[String, int] = {}
	for id: String in _available_materials():
		var minimum: int = 2 if id == "wood" else 1
		var maximum: int = 4 if id == "wood" else 2
		rewards[id] = maxi(1, roundi(rng.randi_range(minimum, maximum) * reward_multiplier()))
	return rewards


func boss_materials() -> Dictionary[String, int]:
	var rewards: Dictionary[String, int] = {}
	for id: String in _available_materials():
		var base_amount: int = 3 if id == "copper_bar" else 2
		if id == "wood":
			base_amount = 4
		rewards[id] = maxi(1, roundi(base_amount * reward_multiplier() * completion_size_multiplier()))
	return rewards


func _available_materials() -> Array[String]:
	var ids: Array[String] = ["wood", "copper_bar"]
	if difficulty >= Difficulty.HARD:
		ids.append("silver_bar")
	if difficulty >= Difficulty.NIGHTMARE:
		ids.append("golden_bar")
	return ids


func enemy_health_multiplier() -> float:
	return [1.0, 1.35, 1.8][difficulty]


func enemy_damage_multiplier() -> float:
	return [1.0, 1.3, 1.65][difficulty]


func enemy_armor_multiplier() -> float:
	return [1.0, 1.2, 1.5][difficulty]


func enemy_budget_bonus() -> int:
	return 0 if difficulty == Difficulty.NORMAL else 1


func completion_size_multiplier() -> float:
	return [1.0, 1.25, 1.5][size]


func boss_health() -> int:
	return [160, 280, 440][difficulty]


func boss_gold_per_coin() -> int:
	return roundi([9, 12, 15][size] * reward_multiplier())


func chest_gold_per_coin() -> int:
	# Boss rewards pay more than chest gold.
	return roundi(reward_multiplier())
