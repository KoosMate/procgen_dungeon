class_name GoldPickup
extends GroundPickup

const SCENE_PATH: String = "res://src/objects/pickups/gold_pickup.tscn"
static var _scene: PackedScene = null

@export var amount: int = 1


static func prepare_resources() -> void:
	if _scene == null:
		_scene = load(SCENE_PATH) as PackedScene


static func drop(anchor: Node3D, gold: int) -> void:
	_spawn(anchor, gold, Vector3.ZERO)


## Spill coins along the horizontal heading.
static func spill(
		anchor: Node3D, gold_per_coin: int, coins: int, direction: Vector3,
		landing_offsets: Array[Vector3] = []
) -> void:
	if gold_per_coin <= 0 or coins <= 0:
		return
	var heading: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if not heading.is_zero_approx():
		heading = heading.normalized()
	for index: int in coins:
		var offset: Vector3 = landing_offsets[index] if index < landing_offsets.size() else Vector3.ZERO
		_spawn(anchor, gold_per_coin, heading, offset)


static func _spawn(anchor: Node3D, gold: int, direction: Vector3, landing_offset: Vector3 = Vector3.ZERO) -> void:
	if gold <= 0:
		return
	if anchor.get_parent() == null:
		return
	prepare_resources()
	var pickup: GoldPickup = _scene.instantiate() as GoldPickup
	pickup.amount = gold
	pickup._toss_from(anchor, direction, landing_offset)


func _collect(_body: Node3D) -> void:
	if _collected:
		return
	# Leave the coin on the floor when the wallet is full.
	if Globals.player_gold_amount >= Globals.MAX_GOLD_AMOUNT:
		return
	_collected = true
	var before: int = Globals.player_gold_amount
	Globals.player_gold_amount += amount
	DamageNumber.spawn_accumulated(self, Globals.player_gold_amount - before,
			" gold", Color.GOLD, TEXT_HEIGHT)
	queue_free()
