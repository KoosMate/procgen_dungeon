class_name SettingsMenu
extends Control
## Swap scenes in the main menu and delegate navigation when embedded.

signal navigation_requested(scene_path: String)

const MAIN_MENU_SCENE: String = "res://src/ui/main_menu.tscn"
const OPTIONS_MENU_SCENE: String = "res://src/ui/options_menu.tscn"
const VIDEO_MENU_SCENE: String = "res://src/ui/video_menu.tscn"

## Set before adding the menu to the tree.
var embedded: bool = false


func _ready() -> void:
	if embedded:
		$Background.visible = false


func _navigate(scene_path: String) -> void:
	if embedded:
		navigation_requested.emit(scene_path)
	else:
		SceneTransition.change_scene_to_file(scene_path)
