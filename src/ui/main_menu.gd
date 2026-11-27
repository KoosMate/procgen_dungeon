extends Control

## Load the starting level by path to keep it out of the menu scene's dependencies.
@export_file("*.tscn") var start_level_path: String
@export var options_scene: PackedScene
@export var credits_scene: PackedScene
@export var quit_game_popup: PopupPanel

@onready var brand: PanelContainer = $SafeArea/Layout/BrandColumn/Brand
@onready var menu_panel: PanelContainer = $SafeArea/Layout/MenuColumn/MenuPanel
@onready var buttons_vbox: VBoxContainer = menu_panel.get_node("MarginContainer/MenuContent/Buttons")
@onready var start_button: Button = buttons_vbox.get_node("StartButton")


func _ready() -> void:
	SaveGame.run_active = false
	SaveGame.status_changed.connect(_update_start_button)
	_update_start_button()
	brand.modulate.a = 0.0
	menu_panel.modulate.a = 0.0
	GlassStyles.wire_menu_buttons(buttons_vbox)
	start_button.grab_focus()
	if not start_level_path.is_empty():
		ResourceLoader.load_threaded_request(start_level_path)
	# Wait for layout before recording tween targets.
	await get_tree().process_frame
	Utils.animate_menu_entrance(brand, 18.0, 0.4)
	Utils.animate_menu_entrance(menu_panel, 28.0, 0.32)


func _update_start_button() -> void:
	start_button.text = "CONTINUE ADVENTURE" if SaveGame.has_progress else "BEGIN ADVENTURE"


func _on_start_button_pressed() -> void:
	# The level handles its own fade from black.
	SceneTransition.change_scene_with_loading(start_level_path, "Loading...", false)


func _on_options_button_pressed() -> void:
	SceneTransition.change_scene_to_packed(options_scene)


func _on_credits_button_pressed() -> void:
	SceneTransition.change_scene_to_packed(credits_scene)


func _on_quit_button_pressed() -> void:
	# Keep a single waiter for the confirmation popup.
	if quit_game_popup.visible:
		return
	quit_game_popup.label_text = SaveGame.quit_message("quit the game")
	quit_game_popup.show()
	await quit_game_popup.close_requested
	quit_game_popup.hide()


func _on_popup_panel_yes_pressed() -> void:
	SaveGame.quit_game(quit_game_popup)
