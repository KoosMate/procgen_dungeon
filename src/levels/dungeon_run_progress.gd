extends Node3D
const BOSS_SCENE: PackedScene = preload("res://src/enemies/skeleton_golem.tscn")
const PORTAL_SCRIPT: Script = preload("res://src/objects/dungeon/return_portal.gd")
const CONFIRMATION_SCENE: PackedScene = preload("res://src/ui/pausable_windows/return_to_hub.tscn")
const HUD_SCENE: PackedScene = preload("res://src/ui/dungeon_run_hud.tscn")
const BOSS_COIN_COUNT: int = 8
const VICTORY_PORTAL_DELAY: float = 3.0
const PORTAL_PLAYER_CLEARANCE: float = 2.0

var host: Node3D
var layout: DungeonLayout
var grid: DungeonTileGrid
var run: DungeonRunConfig
var player: CharacterBody3D
var living_enemies: Dictionary[int, BaseEnemy] = {}
var boss: BaseEnemy
var boss_unlocked: bool = false
var won: bool = false
var _gate: StaticBody3D
var _gate_label: Label3D
var _status: CanvasLayer
var _confirmation: PauseableWindow


func _ready() -> void:
	# Actors, gate, and portals all use world units despite the scaled host.
	top_level = true
	global_transform = Transform3D.IDENTITY
	var level: BaseLevel = host.get_parent() as BaseLevel
	player = level.player
	_confirmation = CONFIRMATION_SCENE.instantiate() as PauseableWindow
	add_child(_confirmation)
	_status = HUD_SCENE.instantiate() as CanvasLayer
	add_child(_status)
	_build_gate()
	_add_portal(layout.start_cell, true)
	# Track minions summoned after the dungeon starts.
	get_tree().node_added.connect(_track_enemy)


func begin() -> void:
	_update_status()
	_check_clear()


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_track_enemy):
		get_tree().node_added.disconnect(_track_enemy)


func _track_enemy(node: Node) -> void:
	if not node is BaseEnemy or not host.is_ancestor_of(node) or node == boss:
		return
	var enemy: BaseEnemy = node as BaseEnemy
	living_enemies[enemy.get_instance_id()] = enemy
	enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
	_update_status()


func _on_enemy_died(enemy: BaseEnemy) -> void:
	living_enemies.erase(enemy.get_instance_id())
	_update_status()
	# Finish the transition outside the physics callback.
	_check_clear.call_deferred()


func _check_clear() -> void:
	if boss_unlocked or not living_enemies.is_empty():
		return
	boss_unlocked = true
	grid.clear_blocked_by(_gate.get_instance_id())
	_gate.queue_free()
	boss = BOSS_SCENE.instantiate() as BaseEnemy
	boss.name = "DungeonBoss"
	boss.apply_run_balance(run)
	boss.max_health = run.boss_health()
	boss.gold_reward = 0
	boss.position = _world_position(layout.boss_cell) + Vector3.UP * 0.05
	boss.died.connect(_on_boss_died, CONNECT_ONE_SHOT)
	add_child(boss)
	_update_status()


func _on_boss_died(enemy: BaseEnemy) -> void:
	if won:
		return
	won = true
	for index: int in range(BOSS_COIN_COUNT):
		var angle: float = TAU * index / BOSS_COIN_COUNT
		GoldPickup.spill(enemy, run.boss_gold_per_coin(), 1, Vector3(cos(angle), 0, sin(angle)))
	var materials: Dictionary[String, int] = run.boss_materials()
	var material_index: int = 0
	for id: String in materials:
		var angle: float = TAU * (material_index + 0.5) / materials.size()
		MaterialPickup.spill(enemy, id, materials[id], Vector3(cos(angle), 0, sin(angle)))
		material_index += 1
	_status.show_victory()
	get_tree().create_timer(VICTORY_PORTAL_DELAY, false).timeout.connect(_spawn_victory_portal)


func _spawn_victory_portal() -> void:
	# Use the player's position after the portal delay.
	var arena: Rect2i = layout.rooms[layout.boss_room].grow(-1)
	var chosen: Vector2i
	var best_distance: float = INF
	var reachable: Dictionary = DungeonTileGrid.flood_fill(grid, grid.world_to_cell(player.global_position))
	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if not reachable.has(cell):
				continue
			var point: Vector3 = _world_position(cell)
			var offset: Vector3 = point - player.global_position
			if Vector2(offset.x, offset.z).length() < PORTAL_PLAYER_CLEARANCE:
				continue
			if not _portal_floor_is_clear(point):
				continue
			var distance: float = Vector2(cell - layout.boss_cell).length_squared()
			if distance < best_distance:
				chosen = cell
				best_distance = distance
	if best_distance == INF:
		get_tree().create_timer(0.25, false).timeout.connect(_spawn_victory_portal)
		return
	_add_portal(chosen, false)


func _portal_floor_is_clear(point: Vector3) -> bool:
	for z: float in [-0.9, 0.0, 0.9]:
		for x: float in [-0.9, 0.0, 0.9]:
			if not grid.is_walkable(grid.world_to_cell(point + Vector3(x, 0, z))):
				return false
	return true


func _update_status() -> void:
	if won:
		return
	if boss_unlocked:
		_status.show_boss()
	else:
		_status.show_enemies(living_enemies.size())
		_gate_label.text = "Boss Room — Locked\n%d enemies remaining" % living_enemies.size()


func _build_gate() -> void:
	_gate = StaticBody3D.new()
	_gate.name = "BossGate"
	_gate.collision_layer = Layers.WALL
	_gate.collision_mask = 0
	_gate.position = _world_position(layout.boss_gate_cell)
	add_child(_gate)
	var width: float = DungeonGeometry.CELL_SIZE * host.global_basis.get_scale().x
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.3, 2.5, width + 0.15)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.25
	_gate.add_child(collision)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = shape.size
	mesh.mesh = box
	mesh.position = collision.position
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.7, 0.18, 0.12)
	mesh.material_override = material
	_gate.add_child(mesh)
	_gate_label = Label3D.new()
	_gate_label.position.y = 2.8
	_gate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_gate_label.font_size = 32
	_gate.add_child(_gate_label)
	grid.block_cell(layout.boss_gate_cell, _gate)


func _add_portal(cell: Vector2i, must_leave: bool) -> void:
	var portal: ReturnPortal = PORTAL_SCRIPT.new() as ReturnPortal
	portal.name = "SpawnPortal" if must_leave else "VictoryPortal"
	portal.player = player
	portal.must_leave_first = must_leave
	portal.position = _world_position(cell)
	portal.return_requested.connect(_confirmation.pause_game)
	add_child(portal)


func _world_position(cell: Vector2i) -> Vector3:
	return DungeonPopulationSpawner._world_position(host, cell)
