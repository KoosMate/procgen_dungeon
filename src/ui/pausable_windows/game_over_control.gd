extends Control
const HUB_SCENE: String = "res://src/levels/hub_world.tscn"
const MENU_SCENE: String = "res://src/ui/main_menu.tscn"
const ACCENT: Color = Color(0.64, 0.32, 0.25)

@onready var window: PauseableWindow = $".."
@onready var hub_button: Button = $Card/Content/VBox/Buttons/HubButton
@onready var menu_button: Button = $Card/Content/VBox/Buttons/MenuButton


func _ready() -> void:
	_style_primary(hub_button)
	_style_secondary(menu_button)

	hub_button.pressed.connect(_on_hub_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


func _on_hub_pressed() -> void:
	# The hub plays its own fade from black.
	_respawn_and_go(HUB_SCENE, false)


func _on_menu_pressed() -> void:
	_respawn_and_go(MENU_SCENE, true)


func _respawn_and_go(scene: String, fade_in: bool) -> void:
	Globals.player_health = Globals.MAX_PLAYER_HEALTH
	window.unpause_game()
	SceneTransition.change_scene_to_file(scene, fade_in)


func _style_primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _glass_style(ACCENT.darkened(0.3), ACCENT))
	button.add_theme_stylebox_override("hover", _glass_style(ACCENT, GlassStyles.GOLDEN_FONT_COLOR))
	button.add_theme_stylebox_override("pressed", _glass_style(ACCENT.darkened(0.5), ACCENT))
	button.add_theme_stylebox_override("focus", _focus_style())
	button.add_theme_color_override("font_color", Color.WHITE)
	button.mouse_entered.connect(button.grab_focus)


func _style_secondary(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _glass_style(GlassStyles.BUTTON_BG, Color(0.49, 0.42, 0.29, 1)))
	button.add_theme_stylebox_override("hover", _glass_style(GlassStyles.BUTTON_HOVER_BG, Color(0.49, 0.42, 0.29, 1)))
	button.add_theme_stylebox_override("pressed", _glass_style(GlassStyles.BUTTON_HOVER_BG, Color(0.49, 0.42, 0.29, 1)))
	button.add_theme_stylebox_override("focus", _focus_style())
	button.add_theme_color_override("font_color", Color(0.89, 0.85, 0.75, 1))
	button.mouse_entered.connect(button.grab_focus)


static func _glass_style(bg: Color, border: Color) -> StyleBoxFlat:
	return GlassStyles.glass(bg, border, 18.0, 14.0)


static func _focus_style() -> StyleBoxFlat:
	return GlassStyles.focus(Color(1, 1, 1, 0.7), 18.0, 14.0)
