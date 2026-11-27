class_name GroundPickup
extends Area3D
## Ground loot animates with an RNG separate from dungeon generation.

const SCATTER_RADIUS: float = 0.35
const SPILL_NEAR: float = 0.45
const SPILL_FAR: float = 0.85
const SPILL_SPREAD: float = 0.3
const HOP_HEIGHT: float = 0.3
const HOP_DURATION: float = 0.45
const SPIN_DURATION: float = 2.2
const BOB_HEIGHT: float = 0.04
const BOB_DURATION: float = 1.4
const TEXT_HEIGHT: float = 0.45

static var _rng: RandomNumberGenerator = null

@onready var _visual: Node3D = $Visual

## Arm spawned pickups after they land.
var _tossed: bool = false
var _collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_start_idle_motion()
	if not _tossed:
		_arm()


func _toss_from(anchor: Node3D, heading: Vector3, landing_offset: Vector3) -> void:
	_tossed = true
	anchor.get_parent().add_child(self)
	global_position = anchor.global_position
	if landing_offset.is_zero_approx():
		_hop_out(heading)
	else:
		_hop_to(landing_offset)


func _hop_out(direction: Vector3) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()

	var offset: Vector3
	if direction.is_zero_approx():
		var angle: float = _rng.randf() * TAU
		# Sample the landing area uniformly across the disc.
		var distance: float = SCATTER_RADIUS * sqrt(_rng.randf())
		offset = Vector3(cos(angle), 0.0, sin(angle)) * distance
	else:
		offset = direction * _rng.randf_range(SPILL_NEAR, SPILL_FAR) \
				+ direction.cross(Vector3.UP) * _rng.randf_range(-SPILL_SPREAD, SPILL_SPREAD)

	_hop_to(offset)


func _hop_to(offset: Vector3) -> void:
	var ground_y: float = position.y
	var drift: Tween = create_tween()
	drift.set_parallel(true)
	drift.tween_property(self, "position:x", position.x + offset.x, HOP_DURATION)
	drift.tween_property(self, "position:z", position.z + offset.z, HOP_DURATION)

	var hop: Tween = create_tween()
	hop.set_trans(Tween.TRANS_QUAD)
	hop.tween_property(self, "position:y", ground_y + HOP_HEIGHT, HOP_DURATION * 0.5) \
			.set_ease(Tween.EASE_OUT)
	hop.tween_property(self, "position:y", ground_y, HOP_DURATION * 0.5) \
			.set_ease(Tween.EASE_IN)
	hop.tween_callback(_arm)


func _start_idle_motion() -> void:
	var spin: Tween = create_tween().set_loops()
	spin.tween_property(_visual, "rotation:y", TAU, SPIN_DURATION).from(0.0)

	var rest_y: float = _visual.position.y
	var bob: Tween = create_tween().set_loops()
	bob.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(_visual, "position:y", rest_y + BOB_HEIGHT, BOB_DURATION * 0.5)
	bob.tween_property(_visual, "position:y", rest_y, BOB_DURATION * 0.5)


## Defer monitoring changes during physics callbacks.
func _arm() -> void:
	set_deferred("monitoring", true)


func _on_body_entered(body: Node3D) -> void:
	if not _collected:
		_collect(body)


func _collect(_body: Node3D) -> void:
	pass
