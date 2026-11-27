extends CanvasLayer

const POTION_PUNCH_SCALE: float = 1.18
const POTION_PUNCH_TINT: Color = Color(1.7, 1.7, 1.7)
const POTION_PUNCH_TIME: float = 0.22

const POTION_EMPTY_SCALE: float = 1.1
const POTION_EMPTY_TIME: float = 0.45
const POTION_EMPTY_BG: Color = Color(0.83, 0.26, 0.29, 0.55)
const POTION_EMPTY_BORDER: Color = Color(0.83, 0.26, 0.29, 0.9)

const KEY_ICON_SIZE: Vector2 = Vector2(42.0, 42.0)
const PROMPT_TEXT_COLOR: Color = Color(0.89, 0.85, 0.75, 1)
const PROMPT_ICON_Q: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_q.svg")
const PROMPT_ICON_E: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_e.svg")
const PROMPT_ICON_SHIFT: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_shift.svg")
const PROMPT_ICON_CTRL: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_ctrl.svg")
const PROMPT_ICON_F: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_f.svg")
const PROMPT_ICON_SPACE: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_space.svg")
const PROMPT_ICON_R: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_r.svg")
const PROMPT_ICON_I: Texture2D = preload(
		"res://graphics/ui/kenney_prompts/Keyboard & Mouse/keyboard_i.svg")

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var gold_label: Label = %GoldLabel
@onready var potion_label: Label = %PotionLabel
@onready var potion_panel: PanelContainer = $PotionField/Panel
@onready var helper_prompts: VBoxContainer = $HelperPrompts

var _potion_punch: Tween
var _potion_style: StyleBoxFlat
var _potion_bg_color: Color
var _potion_border_color: Color

func _ready() -> void:
	health_bar.max_value = Globals.MAX_PLAYER_HEALTH
	_setup_potion_style()
	_build_helper_prompts()

	Globals.player_health_changed.connect(_on_player_health_changed)
	Globals.player_gold_amount_changed.connect(_on_player_gold_changed)
	Globals.pause_menu_active_changed.connect(_on_pause_menu_active_changed)
	# Animate only potion changes after the initial fill.
	PlayerInventory.potions_changed.connect(_on_potions_changed.bind(true))
	PlayerInventory.potion_use_refused.connect(_punch_potion_empty)
	potion_panel.resized.connect(_center_potion_pivot)

	_on_player_health_changed(Globals.player_health)
	_on_player_gold_changed(Globals.player_gold_amount)
	_on_potions_changed(PlayerInventory.potions)
	_on_pause_menu_active_changed(Globals.pause_menu_active)
	_center_potion_pivot()

func _build_helper_prompts() -> void:
	var prompts: Array = [
		["Attack", [PROMPT_ICON_SPACE]],
		["Enemy Lock", [PROMPT_ICON_CTRL]],
		["Dash", [PROMPT_ICON_SHIFT]],
		["Interact", [PROMPT_ICON_F]],
		["Rotate camera", [PROMPT_ICON_Q, PROMPT_ICON_E]],
		["Potion", [PROMPT_ICON_R]],
		["Inventory", [PROMPT_ICON_I]],
	]
	for prompt: Array in prompts:
		helper_prompts.add_child(_make_prompt_row(prompt[0], prompt[1]))

func _make_prompt_row(prompt_text: String, icons: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.y = 44.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)

	var icon_group: HBoxContainer = HBoxContainer.new()
	icon_group.custom_minimum_size.x = KEY_ICON_SIZE.x * 2.0 + 2.0
	icon_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_group.add_theme_constant_override("separation", 2)
	row.add_child(icon_group)
	for icon_texture: Texture2D in icons:
		var icon: TextureRect = TextureRect.new()
		icon.custom_minimum_size = KEY_ICON_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.texture = icon_texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_group.add_child(icon)

		# The letters are transparent cutouts in the key textures.
		var backing: ColorRect = ColorRect.new()
		backing.color = GlassStyles.PANEL_BG
		backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backing.show_behind_parent = true
		backing.size = Vector2(26, 16)
		icon.add_child(backing)
		backing.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)

	var label: Label = Label.new()
	label.text = prompt_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", PROMPT_TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.04, 1.0))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 14)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return row

func _on_pause_menu_active_changed(is_active: bool) -> void:
	helper_prompts.visible = not is_active

func _on_player_health_changed(new_health: int) -> void:
	health_bar.value = new_health
	health_label.text = str(new_health)

func _on_player_gold_changed(new_amount: int) -> void:
	gold_label.text = str(new_amount)

func _on_potions_changed(new_count: int, punch: bool = false) -> void:
	potion_label.text = str(new_count)
	if punch:
		_punch_potion_spent()

## Only the potion panel should flash when the stack is empty.
func _setup_potion_style() -> void:
	_potion_style = potion_panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	potion_panel.add_theme_stylebox_override("panel", _potion_style)
	_potion_bg_color = _potion_style.bg_color
	_potion_border_color = _potion_style.border_color

## Center the pivot so the panel grows in place.
func _center_potion_pivot() -> void:
	potion_panel.pivot_offset = potion_panel.size * 0.5

## Start at full emphasis and tween back to the resting size and color.
func _begin_potion_punch(from_scale: float, time: float) -> Tween:
	if _potion_punch != null and _potion_punch.is_valid():
		_potion_punch.kill()
	potion_panel.modulate = Color.WHITE
	_potion_style.bg_color = _potion_bg_color
	_potion_style.border_color = _potion_border_color
	potion_panel.scale = Vector2.ONE * from_scale

	_potion_punch = create_tween().set_parallel(true)
	_potion_punch.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_potion_punch.tween_property(potion_panel, "scale", Vector2.ONE, time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return _potion_punch

func _punch_potion_spent() -> void:
	var tween: Tween = _begin_potion_punch(POTION_PUNCH_SCALE, POTION_PUNCH_TIME)
	potion_panel.modulate = POTION_PUNCH_TINT
	tween.tween_property(potion_panel, "modulate", Color.WHITE, POTION_PUNCH_TIME)

func _punch_potion_empty() -> void:
	var tween: Tween = _begin_potion_punch(POTION_EMPTY_SCALE, POTION_EMPTY_TIME)
	tween.tween_property(_potion_style, "bg_color", _potion_bg_color, POTION_EMPTY_TIME) \
			.from(POTION_EMPTY_BG)
	tween.tween_property(_potion_style, "border_color", _potion_border_color, POTION_EMPTY_TIME) \
			.from(POTION_EMPTY_BORDER)
