class_name Necromancer
extends KitingEnemy

const MINIONS_PER_CAST: int = 2
const SUMMON_RETRY_DELAY: float = 1.0
const SPAWN_DIRECTIONS: int = 12
const SPAWN_RADII: Array[float] = [0.8, 1.2, 1.6, 2.0, 2.5, 3.0, 4.0, 5.0]
const MINION_SEPARATION: float = 0.45
const CAPSULE_CENTER_HEIGHT: float = 0.3835
const MINION_SCENE: PackedScene = preload("res://src/enemies/skeleton_minion.tscn")
const MINION_COLLISION_SHAPE: Shape3D = preload("res://src/enemies/base_enemy_collision_shape.tres")

@export_group("Summoning")
## Round up to leave room for complete pairs of minions.
@export_range(2, 100, 2, "or_greater") var max_summoned_minions: int = 4:
	set(value):
		max_summoned_minions = maxi(2, value)
		if max_summoned_minions % 2 != 0:
			max_summoned_minions += 1
## A successful cast or a loss from a full roster starts this cooldown.
@export_range(0.0, 300.0, 0.5, "or_greater") var summon_cooldown: float = 37.5
@export var summon_anim: String = "combat_ranged/Ranged_Magic_Summon"
## Playback speed also sets the cast duration.
@export_range(0.1, 10.0, 0.1, "or_greater") var summon_speed: float = 1.6

var _summon_cooldown_left: float = 0.0
var _summon_retry_left: float = 0.0
var _summoned_minions: Array[BaseEnemy] = []


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_summon_cooldown_left = maxf(0.0, _summon_cooldown_left - delta)
	_summon_retry_left = maxf(0.0, _summon_retry_left - delta)


func engagement_state() -> String:
	var can_summon: bool = (
		_summoned_minions.size() < max_summoned_minions
		and _summon_cooldown_left <= 0.0
		and _summon_retry_left <= 0.0
	)
	return "Summon" if can_summon else "KeepDistance"


func summon_minions() -> void:
	var available_slots: int = max_summoned_minions - _summoned_minions.size()
	var summon_count: int = mini(MINIONS_PER_CAST, available_slots)
	var spawn_parent: Node = get_parent()
	if summon_count <= 0 or spawn_parent == null:
		return

	var spawned_count: int = 0
	for spawn_position: Vector3 in _find_spawn_positions(summon_count):
		var minion_node: Node = MINION_SCENE.instantiate()
		if not minion_node is SkeletonMinion:
			minion_node.queue_free()
			continue
		var minion: SkeletonMinion = minion_node as SkeletonMinion
		if run_config != null:
			minion.apply_run_balance(run_config)
		spawn_parent.add_child(minion)
		# Apply the caster's scale on top of the minion's own size.
		minion.scale *= scale
		minion.global_position = spawn_position
		_summoned_minions.append(minion)
		minion.died.connect(_on_summoned_minion_died, CONNECT_ONE_SHOT)
		minion.begin_summoned_spawn()
		spawned_count += 1

	if spawned_count > 0:
		_summon_cooldown_left = summon_cooldown
	if spawned_count < summon_count:
		# Wait before retrying when there is too little space.
		_summon_retry_left = SUMMON_RETRY_DELAY


func _on_summoned_minion_died(minion: BaseEnemy) -> void:
	var was_at_maximum: bool = _summoned_minions.size() >= max_summoned_minions
	_summoned_minions.erase(minion)
	if was_at_maximum:
		_summon_cooldown_left = summon_cooldown


func _find_spawn_positions(requested_count: int) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var world_scale: Vector3 = global_basis.get_scale().abs()
	var horizontal_scale: float = maxf(world_scale.x, world_scale.z)
	var separation: float = MINION_SEPARATION * horizontal_scale

	for ring_index: int in range(SPAWN_RADII.size()):
		var radius: float = SPAWN_RADII[ring_index] * horizontal_scale
		# Stagger the rings so they cover each other's gaps.
		var angle_offset: float = PI / float(SPAWN_DIRECTIONS) if ring_index % 2 == 1 else 0.0
		for direction_index: int in range(SPAWN_DIRECTIONS):
			var angle: float = TAU * float(direction_index) / float(SPAWN_DIRECTIONS) + angle_offset
			var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var candidate: Vector3 = global_position + direction * radius
			var ground_hit: Dictionary = _find_ground(candidate, space, world_scale.y)
			if ground_hit.is_empty():
				continue
			var spawn_position: Vector3 = ground_hit["position"]
			if not _is_separated(spawn_position, positions, separation):
				continue
			if not _has_clear_path(spawn_position, space, world_scale.y):
				continue
			if not _has_clearance(spawn_position, space, world_scale):
				continue
			positions.append(spawn_position)
			if positions.size() == requested_count:
				return positions

	return positions


func _find_ground(candidate: Vector3, space: PhysicsDirectSpaceState3D, scale_y: float) -> Dictionary:
	var ray_height: float = maxf(1.0, scale_y * 2.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		candidate + Vector3.UP * ray_height,
		candidate + Vector3.DOWN * ray_height,
		Layers.GROUND,
		[get_rid()]
	)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return {}

	var normal: Vector3 = hit["normal"]
	var ground_position: Vector3 = hit["position"]
	var max_height_difference: float = maxf(0.25, scale_y * 0.75)
	if normal.dot(Vector3.UP) < 0.7:
		return {}
	if absf(ground_position.y - global_position.y) > max_height_difference:
		return {}
	return hit


func _has_clear_path(spawn_position: Vector3, space: PhysicsDirectSpaceState3D, scale_y: float) -> bool:
	var center_offset: Vector3 = Vector3.UP * CAPSULE_CENTER_HEIGHT * scale_y
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + center_offset,
		spawn_position + center_offset,
		Layers.BODIES,
		[get_rid()]
	)
	return space.intersect_ray(query).is_empty()


func _has_clearance(spawn: Vector3, space: PhysicsDirectSpaceState3D, world_scale: Vector3) -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = MINION_COLLISION_SHAPE
	query.transform = Transform3D(
		Basis.IDENTITY.scaled(world_scale),
		spawn + Vector3.UP * (CAPSULE_CENTER_HEIGHT * world_scale.y + 0.02)
	)
	query.collision_mask = Layers.BODIES
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_shape(query, 1).is_empty()


func _is_separated(candidate: Vector3, positions: Array[Vector3], separation: float) -> bool:
	for position: Vector3 in positions:
		if candidate.distance_to(position) < separation:
			return false
	return true
