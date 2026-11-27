extends "res://src/interactables/interactable.gd"


func interact() -> void:
	var window: PauseableWindow = get_tree().get_first_node_in_group(
			&"dungeon_select_window") as PauseableWindow
	if window:
		window.toggle_window()
