extends Node
## Load settings and progress before opening the main menu.

const MAIN_MENU_SCENE := "res://src/ui/main_menu.tscn"


func _ready() -> void:
	ProfileSettings.load_settings()
	SaveGame.initialize()
	get_tree().change_scene_to_file.bind(_pick_next_scene()).call_deferred()


func _pick_next_scene() -> String:
	var override := DevConfig.boot_scene_override()
	if override.is_empty():
		return MAIN_MENU_SCENE
	if not ResourceLoader.exists(override):
		push_warning("[DevConfig] boot scene does not exist, falling back to menu: " + override)
		return MAIN_MENU_SCENE
	print("[DevConfig] skipping menu, booting into " + override)
	return override
