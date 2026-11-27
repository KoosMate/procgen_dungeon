class_name DungeonPopulationSpawner
extends Node

const CHEST_SCENE: PackedScene = preload("res://src/objects/dungeon/treasure_chest.tscn")
const ENEMY_SCENES: Dictionary = {
	"rogue": preload("res://src/enemies/skeleton_rogue.tscn"),
	"warrior": preload("res://src/enemies/skeleton_warrior.tscn"),
	"mage": preload("res://src/enemies/skeleton_mage.tscn"),
	"necromancer": preload("res://src/enemies/necromancer.tscn"),
}


func build(layout: DungeonLayout, host: Node3D, grid: DungeonTileGrid, run: DungeonRunConfig) -> void:
	var contents: Node3D = Node3D.new()
	contents.name = "Population"
	# Spawn actors and loot at world scale.
	contents.top_level = true
	add_child(contents)
	contents.global_transform = Transform3D.IDENTITY
	for spawn: Dictionary in layout.chest_spawns:
		var chest: Node3D = CHEST_SCENE.instantiate()
		var cell: Vector2i = spawn["cell"]
		var facing: Vector2i = spawn["facing"]
		chest.position = _world_position(host, cell)
		var heading: Vector3 = host.global_basis * Vector3(facing.x, 0, facing.y)
		chest.rotation.y = atan2(heading.x, heading.z)
		chest.set("coin_count", spawn["coin_count"])
		chest.set("coin_value", spawn["coin_value"])
		chest.set("material_rewards", spawn["materials"])
		contents.add_child(chest)
		# Opening a chest keeps its collider in place.
		grid.block_cell(cell, chest)
	for spawn: Dictionary in layout.enemy_spawns:
		var scene: PackedScene = ENEMY_SCENES[spawn["kind"]]
		var enemy: BaseEnemy = scene.instantiate() as BaseEnemy
		enemy.apply_run_balance(run)
		enemy.position = _world_position(host, spawn["cell"]) + Vector3.UP * 0.05
		enemy.rotation.y = spawn["yaw"]
		contents.add_child(enemy)


static func _world_position(host: Node3D, cell: Vector2i) -> Vector3:
	return host.to_global(Vector3(
			cell.x * DungeonGeometry.CELL_SIZE, DungeonGeometry.FLOOR_TOP,
			cell.y * DungeonGeometry.CELL_SIZE))
