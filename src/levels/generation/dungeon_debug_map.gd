class_name DungeonDebugMap
extends Control

const MAP_ORIGIN: Vector2 = Vector2(12, 58)

var layout: DungeonLayout
var _scale: float


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(20, 150)
	custom_minimum_size = Vector2(304, 414)
	size = custom_minimum_size


func display(generated_layout: DungeonLayout) -> void:
	layout = generated_layout
	_scale = 280.0 / maxf(layout.bounds.size.x, layout.bounds.size.y)
	show()
	queue_redraw()


func _draw() -> void:
	if layout == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.075, 0.065, 0.95))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(12, 20), "Seed %d" % layout.run_seed, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_string(font, Vector2(12, 40), "%d rooms / %d cave regions" % [
		layout.rooms.size(), layout.cave_rooms.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	for cell: Vector2i in layout.floor_cells:
		var color: Color = Color(0.43, 0.43, 0.39)
		if layout.corridor_cells.has(cell):
			color = Color(0.67, 0.52, 0.27)
		draw_rect(_cell_rect(cell), color)
	for cell: Vector2i in layout.removed_cells:
		draw_rect(_cell_rect(cell), Color(0.75, 0.23, 0.18))
	for partition: Rect2i in layout.partitions:
		draw_rect(_grid_rect(partition), Color(0.3, 0.46, 0.55), false, 1.0)
	for room: Rect2i in layout.rooms:
		draw_rect(_grid_rect(room), Color(0.76, 0.73, 0.64), false, 1.0)
	for edge: Vector2i in layout.connections:
		draw_line(_center(layout.rooms[edge.x].get_center()),
				_center(layout.rooms[edge.y].get_center()), Color(0.8, 0.66, 0.4, 0.6), 1.0)
	draw_circle(_center(layout.start_cell), 3.0, Color(0.36, 0.76, 0.4))
	for spawn: Dictionary in layout.enemy_spawns:
		draw_circle(_center(spawn["cell"]), 2.5, Color(0.9, 0.55, 0.35))
	for spawn: Dictionary in layout.chest_spawns:
		var center: Vector2 = _center(spawn["cell"])
		draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)), Color(0.9, 0.78, 0.4))
	draw_string(font, Vector2(12, 358), "Gold: corridors / green: start",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	draw_string(font, Vector2(12, 380), "Red: removed unreachable floor",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	draw_string(font, Vector2(12, 402), "%d enemies / %d chests" % [
		layout.enemy_spawns.size(), layout.chest_spawns.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 13)


func _grid_rect(rect: Rect2i) -> Rect2:
	return Rect2(MAP_ORIGIN + Vector2(rect.position) * _scale, Vector2(rect.size) * _scale)


func _cell_rect(cell: Vector2i) -> Rect2:
	return _grid_rect(Rect2i(cell, Vector2i.ONE))


func _center(cell: Vector2i) -> Vector2:
	return MAP_ORIGIN + (Vector2(cell) + Vector2.ONE * 0.5) * _scale
