extends "res://src/ui/pausable_windows/pausable_window.gd"
func _ready() -> void:
	super._ready()
	closes_on_pause_action = false
	Globals.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	# Death takes over the pause lock from any open window.
	while Globals.pause_menu_active:
		await get_tree().process_frame
	pause_game()
