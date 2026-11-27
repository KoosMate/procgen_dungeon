extends "res://src/ui/pausable_windows/pausable_window.gd"
## Find the entrance window from the interaction area by group.

const GROUP: StringName = &"dungeon_select_window"


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
