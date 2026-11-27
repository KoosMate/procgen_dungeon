extends Node3D
## The chest opens toward local +Z.
const SPILL_AXIS: Vector3 = Vector3.BACK
## Release loot as the lid animation ends.
const SPILL_DELAY: float = 0.3

@export var coin_value: int = 1
@export var coin_count: int = 4
## Hand-placed chests use the default bundle.
@export var material_rewards: Dictionary[String, int] = {"wood": 1, "copper_bar": 1}

var is_open: bool = false
@onready var chest_model: Node3D = $ChestModel


func open() -> void:
	if is_open:
		return
	is_open = true
	chest_model.play_open_anim()

	var spill_delay: Tween = create_tween()
	spill_delay.tween_interval(SPILL_DELAY)
	spill_delay.tween_callback(_spill_loot)


func _spill_loot() -> void:
	# Keep coin and material landing slots apart.
	var coin_offsets: Array[Vector3] = []
	for index: int in range(coin_count):
		var columns: int = mini(3, coin_count - (index / 3) * 3)
		var offset: Vector3 = Vector3((index % 3 - (columns - 1) * 0.5) * 0.3,
				0.0, 0.65 + (index / 3) * 0.25)
		coin_offsets.append(global_basis * offset)
	GoldPickup.spill(self, coin_value, coin_count, global_basis * SPILL_AXIS, coin_offsets)
	var ids: Array[String] = []
	for id: String in material_rewards:
		if material_rewards[id] > 0 and Crafting.MATERIAL_IDS.has(id):
			ids.append(id)
	for index: int in range(ids.size()):
		var columns: int = mini(2, ids.size() - (index / 2) * 2)
		var offset: Vector3 = Vector3((index % 2 - (columns - 1) * 0.5) * 0.9,
				0, 1.35 + (index / 2) * 0.65)
		MaterialPickup.spill(self, ids[index], material_rewards[ids[index]],
				global_basis * SPILL_AXIS, global_basis * offset)
