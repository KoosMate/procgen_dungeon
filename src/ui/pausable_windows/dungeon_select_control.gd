extends Control
const DUNGEON_SCENE: String = "res://src/levels/dungeon.tscn"
const ACCENT: Color = Color(0.76, 0.65, 0.43, 1)

@onready var window: PauseableWindow = $".."
@onready var size_row: HBoxContainer = $Card/Content/VBox/SizeSection/SizeRow
@onready var difficulty_row: HBoxContainer = $Card/Content/VBox/DiffSection/DifficultyRow
@onready var layout_value: Label = $Card/Content/VBox/Preview/PreviewMargin/PreviewGrid/LayoutRow/LayoutValue
@onready var rooms_value: Label = $Card/Content/VBox/Preview/PreviewMargin/PreviewGrid/RoomsRow/RoomsValue
@onready var reward_value: Label = $Card/Content/VBox/Preview/PreviewMargin/PreviewGrid/RewardRow/RewardValue
@onready var descend_button: Button = $Card/Content/VBox/Buttons/DescendButton
@onready var cancel_button: Button = $Card/Content/VBox/Buttons/CancelButton

# A selected segment uses the pressed style.
var _seg_normal: StyleBoxFlat = _glass_style(
		GlassStyles.BUTTON_BG, GlassStyles.BUTTON_BORDER)
var _seg_hover: StyleBoxFlat = _glass_style(
		GlassStyles.BUTTON_HOVER_BG, GlassStyles.BUTTON_HOVER_BORDER)
var _seg_active: StyleBoxFlat = _glass_style(
		Color(0.32, 0.275, 0.18, 1), ACCENT)
var _seg_active_hover: StyleBoxFlat = _glass_style(
		Color(0.38, 0.33, 0.23, 1), ACCENT)
var _seg_focus: StyleBoxFlat = _focus_style()

var _config: DungeonRunConfig = DungeonRunConfig.new()
var _size_group: ButtonGroup = ButtonGroup.new()
var _difficulty_group: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	_build_size_options()
	_build_difficulty_options()
	_style_action_buttons()

	descend_button.pressed.connect(_on_descend_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	_refresh_preview()


func _build_size_options() -> void:
	for value: int in DungeonRunConfig.sizes():
		var button: Button = _make_segment(DungeonRunConfig.size_name(value), _size_group)
		button.button_pressed = value == _config.size
		button.toggled.connect(_on_size_toggled.bind(value))
		size_row.add_child(button)


func _build_difficulty_options() -> void:
	for value: int in DungeonRunConfig.difficulties():
		var button: Button = _make_segment(DungeonRunConfig.difficulty_name(value), _difficulty_group)
		button.tooltip_text = [
			"Start here. Wood and copper rewards; starter equipment is enough.",
			"Stronger enemies and silver rewards. Copper equipment recommended.",
			"Dangerous enemies and golden rewards. Silver equipment recommended.",
		][value]
		button.button_pressed = value == _config.difficulty
		button.toggled.connect(_on_difficulty_toggled.bind(value))
		difficulty_row.add_child(button)


func _on_size_toggled(pressed: bool, value: int) -> void:
	if pressed:
		_config.size = value as DungeonRunConfig.Size
		_refresh_preview()


func _on_difficulty_toggled(pressed: bool, value: int) -> void:
	if pressed:
		_config.difficulty = value as DungeonRunConfig.Difficulty
		_refresh_preview()


func _make_segment(text: String, group: ButtonGroup) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", _seg_normal)
	button.add_theme_stylebox_override("hover", _seg_hover)
	button.add_theme_stylebox_override("pressed", _seg_active)
	button.add_theme_stylebox_override("hover_pressed", _seg_active_hover)
	button.add_theme_stylebox_override("focus", _seg_focus)
	button.add_theme_color_override("font_color", Color(0.89, 0.85, 0.75, 1))
	button.add_theme_color_override("font_hover_color", Color(1, 0.94, 0.84))
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	button.add_theme_constant_override("outline_size", 4)
	button.mouse_entered.connect(button.grab_focus)
	return button


func _style_action_buttons() -> void:
	for button: Button in [descend_button, cancel_button]:
		button.mouse_entered.connect(button.grab_focus)


func _refresh_preview() -> void:
	var grid: Vector2i = _config.grid_size()
	layout_value.text = "%d x %d grid" % [grid.x, grid.y]
	rooms_value.text = _config.room_estimate()
	reward_value.text = "x %s gold and materials" % _format_multiplier(_config.reward_multiplier())
	reward_value.tooltip_text = "Boss: %d gold plus materials. Larger dungeons increase completion rewards." % (
			8 * _config.boss_gold_per_coin())


func _format_multiplier(value: float) -> String:
	return "%.2f" % value if not is_equal_approx(value, roundf(value)) else str(int(value))


func _on_descend_pressed() -> void:
	if not SaveGame.begin_dungeon():
		reward_value.text = "Save failed. Cannot enter."
		reward_value.tooltip_text = SaveGame.status_text
		return
	# Roll a fresh seed each time the player confirms a descent.
	_config.roll_seed()
	DungeonRunConfig.pending = _config
	window.unpause_game()
	SceneTransition.change_scene_with_loading(DUNGEON_SCENE, "Generating dungeon...", false)


func _on_cancel_pressed() -> void:
	window.unpause_game()


static func _glass_style(bg: Color, border: Color) -> StyleBoxFlat:
	return GlassStyles.glass(bg, border, 16.0, 8.0)


static func _focus_style() -> StyleBoxFlat:
	return GlassStyles.focus(Color(0.76, 0.65, 0.43, 1), 16.0, 8.0)
