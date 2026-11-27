class_name Fireball
extends Area3D
## Fireballs pass through allies and hit scenery or the player's hurtbox.

const SCENE_PATH: String = "res://src/combat/fireball.tscn"

## The scene adds the player hurtbox. Mages use this mask to check line of fire.
const BLOCKING_MASK: int = Layers.SOLID_WORLD

const IMPACT_TIME: float = 0.12
const SPAWN_POP: float = 0.12
## Match the projectile's collision sphere.
const COLLISION_RADIUS: float = 0.09

static var _scene: PackedScene = null

var _hit: HitData = null
var _velocity: Vector3 = Vector3.ZERO
var _distance_left: float = 0.0
var _spent: bool = false
var _spawn_tween: Tween

@onready var _core: MeshInstance3D = $Core
@onready var _collision: CollisionShape3D = $CollisionShape3D


## Preload the scene before the first volley.
static func prepare_resources() -> void:
	if _scene == null:
		_scene = load(SCENE_PATH) as PackedScene


## Pass a separate hit record to each projectile for impact knockback.
static func launch(
		caster: Node3D,
		origin: Vector3,
		direction: Vector3,
		hit: HitData,
		speed: float,
		travel: float,
		size_scale: float = 1.0
) -> void:
	var parent: Node = caster.get_parent()
	if parent == null or direction.is_zero_approx() or speed <= 0.0 or travel <= 0.0:
		return
	prepare_resources()
	var fireball: Fireball = _scene.instantiate() as Fireball
	fireball._hit = hit
	fireball._velocity = direction.normalized() * speed
	fireball._distance_left = travel
	fireball.scale = Vector3.ONE * size_scale
	parent.add_child(fireball)
	fireball.global_position = origin


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	# Defer monitoring changes when a cast ends during physics.
	set_deferred("monitoring", true)
	_core.scale = Vector3.ZERO
	_spawn_tween = create_tween()
	_spawn_tween.tween_property(_core, "scale", Vector3.ONE, SPAWN_POP) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	var step: Vector3 = _velocity * delta
	_distance_left -= step.length()
	if _distance_left <= 0.0:
		_extinguish()
		return
	# Sweep each step so fast fireballs hit thin scenery.
	var direction: Vector3 = _velocity.normalized()
	var look_ahead: float = step.length() + COLLISION_RADIUS * scale.x
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			global_position, global_position + direction * look_ahead, BLOCKING_MASK)
	# Also stop projectiles that start a step inside solid geometry.
	query.hit_from_inside = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit["position"] - direction * COLLISION_RADIUS * scale.x
		_extinguish()
		return
	global_position += step


func _on_area_entered(area: Area3D) -> void:
	if _spent or area is not Hurtbox:
		return
	if _hit != null:
		# Apply knockback along the flight path.
		var push: Vector3 = Vector3(_velocity.x, 0.0, _velocity.z)
		if push.is_zero_approx():
			_hit.knockback = Vector3.ZERO
		else:
			_hit.knockback = push.normalized() * _hit.knockback_strength
		(area as Hurtbox).take_hit(_hit)
	_extinguish()


func _on_body_entered(_body: Node3D) -> void:
	if _spent:
		return
	_extinguish()


func _extinguish() -> void:
	if _spent:
		return
	_spent = true
	set_physics_process(false)
	set_deferred("monitoring", false)
	_collision.set_deferred("disabled", true)
	# Stop the spawn tween before the impact tween takes over.
	if _spawn_tween != null and _spawn_tween.is_valid():
		_spawn_tween.kill()
	var impact: Tween = create_tween()
	impact.tween_property(_core, "scale", Vector3.ZERO, IMPACT_TIME)
	impact.tween_callback(queue_free)
