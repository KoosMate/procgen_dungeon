extends Node
## Run tests/dungeon_run_checks.tscn headlessly to check reachability and repeatability.


func _ready() -> void:
	var generator: DungeonGenerator = DungeonGenerator.new()
	var count: int = _check_layouts(generator)
	generator.free()
	if count != 144:
		push_error("Expected 144 dungeon layouts, checked %d." % count)
		get_tree().quit(1)
		return
	print("Dungeon reachability and repeatability checks passed: %d layouts." % count)
	get_tree().quit()


func _check_layouts(generator: DungeonGenerator) -> int:
	var count: int = 0
	for size: DungeonRunConfig.Size in DungeonRunConfig.sizes():
		for difficulty: DungeonRunConfig.Difficulty in DungeonRunConfig.difficulties():
			for run_seed: int in range(16):
				var run: DungeonRunConfig = DungeonRunConfig.new()
				run.run_seed = run_seed
				run.size = size
				run.difficulty = difficulty
				var layout: DungeonLayout = generator.generate(run, null, null, true)
				assert(layout.accepted)
				assert(layout.boss_room != layout.start_room)
				assert(not layout.cave_rooms.has(layout.boss_room))
				var blocked: Dictionary = {layout.boss_gate_cell: true}
				var reached: Dictionary = DungeonTileGrid.flood_fill(layout.make_grid(), layout.start_cell, blocked)
				assert(not reached.has(layout.boss_cell))
				for spawn: Dictionary in layout.enemy_spawns:
					assert(spawn.kind != "golem" and spawn.room != layout.boss_room)
					assert(reached.has(spawn.cell))
				for spawn: Dictionary in layout.chest_spawns:
					assert(spawn.room != layout.boss_room and reached.has(spawn.cell))
				var again: DungeonLayout = generator.generate(run, null, null, true)
				assert(layout.floor_cells == again.floor_cells)
				assert(layout.enemy_spawns == again.enemy_spawns)
				assert(layout.chest_spawns == again.chest_spawns)
				count += 1
	return count
