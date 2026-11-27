extends Control
const ICON_SIZE: Vector2 = Vector2(48, 48)
const MATERIALS_SEPARATION: int = 8
## Keep recipe rows aligned when Craft changes to Owned.
const CRAFT_BUTTON_MIN_WIDTH: float = 92.0
const OWNED_FONT_COLOR: Color = GlassStyles.GOLDEN_FONT_COLOR

const NAME_FONT_SIZE: int = 22
const COST_FONT_SIZE: int = 14
const COST_FONT_COLOR: Color = Color(0.67, 0.64, 0.56, 1)
const NAME_COST_SEPARATION: int = 1
const RECIPE_SEPARATION: int = 12
const ROW_SEPARATION: int = 14
const RECIPE_DIVIDER_COLOR: Color = Color(0.49, 0.42, 0.29, 1)

var _craft_style_normal: StyleBoxFlat = GlassStyles.button_normal()
var _craft_style_hover: StyleBoxFlat = GlassStyles.button_hover()
var _craft_style_pressed: StyleBoxFlat = GlassStyles.button_pressed()
var _craft_style_disabled: StyleBoxFlat = GlassStyles.button_disabled()
var _craft_style_owned: StyleBoxFlat = GlassStyles.golden()
var _craft_style_focus: StyleBoxFlat = GlassStyles.focus()

var _craft_buttons: Dictionary[String, Button] = {}
var _material_values: Dictionary[String, Label] = {}  # GOLD_ID + material ids

@onready var recipe_list: VBoxContainer = $VBoxContainer/HBoxContainer/Recipes/PanelContainer/VBoxContainer/MarginContainer/ScrollContainer/ScrollMargin/RecipeList
@onready var materials_vbox: VBoxContainer = $VBoxContainer/HBoxContainer/Materials/PanelContainer/VBoxContainer/MarginContainer/VBoxContainer


func _ready() -> void:
	_build_material_rows()
	_build_recipe_rows()

	Crafting.materials_changed.connect(_refresh)
	Globals.player_gold_amount_changed.connect(_refresh.unbind(1))
	PlayerInventory.changed.connect(_refresh)  # backpack space affects craftability
	visibility_changed.connect(_on_visibility_changed)
	_refresh()


func _build_material_rows() -> void:
	materials_vbox.add_theme_constant_override("separation", MATERIALS_SEPARATION)
	materials_vbox.add_child(HSeparator.new())

	_material_values[Crafting.GOLD_ID] = GlassStyles.add_value_row(materials_vbox, "Gold")
	for id: String in Crafting.MATERIAL_IDS:
		_material_values[id] = GlassStyles.add_value_row(materials_vbox, Crafting.MATERIAL_NAMES[id])


func _build_recipe_rows() -> void:
	recipe_list.add_theme_constant_override("separation", RECIPE_SEPARATION)
	var first: bool = true
	for item: Item in Crafting.craftable_items():
		if not first:
			recipe_list.add_child(_make_recipe_divider())
		first = false
		recipe_list.add_child(_make_recipe_row(item))


func _make_recipe_divider() -> HSeparator:
	var divider: HSeparator = HSeparator.new()
	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = RECIPE_DIVIDER_COLOR
	line.thickness = 1
	divider.add_theme_stylebox_override("separator", line)
	return divider


func _make_recipe_row(item: Item) -> Control:
	var icon: TextureRect = TextureRect.new()
	icon.texture = item.icon
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.tooltip_text = item.tooltip()
	RichTooltip.attach(icon)

	var name_label: Label = Label.new()
	name_label.text = item.name
	name_label.theme_type_variation = &"GlassLabel"
	name_label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	name_label.add_theme_color_override("font_color", InventorySlot.TIER_COLORS[item.tier])

	var cost_label: Label = Label.new()
	cost_label.text = _cost_text(item)
	cost_label.theme_type_variation = &"GlassLabel"
	cost_label.add_theme_font_size_override("font_size", COST_FONT_SIZE)
	cost_label.add_theme_color_override("font_color", COST_FONT_COLOR)

	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_box.add_theme_constant_override("separation", NAME_COST_SEPARATION)
	text_box.add_child(name_label)
	text_box.add_child(cost_label)

	var craft_button: Button = Button.new()
	craft_button.text = "Craft"
	craft_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	craft_button.custom_minimum_size = Vector2(CRAFT_BUTTON_MIN_WIDTH, 0)
	craft_button.add_theme_stylebox_override("normal", _craft_style_normal)
	craft_button.add_theme_stylebox_override("hover", _craft_style_hover)
	craft_button.add_theme_stylebox_override("pressed", _craft_style_pressed)
	craft_button.add_theme_stylebox_override("focus", _craft_style_focus)
	craft_button.pressed.connect(_on_craft_pressed.bind(item.id))
	_craft_buttons[item.id] = craft_button

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	row.add_child(icon)
	row.add_child(text_box)
	row.add_child(craft_button)
	return row


func _cost_text(item: Item) -> String:
	var parts: PackedStringArray = []
	for material_id: String in item.cost:
		var material_name: String = "Gold" if material_id == Crafting.GOLD_ID \
				else Crafting.MATERIAL_NAMES.get(material_id, material_id)
		parts.append("%d %s" % [item.cost[material_id], material_name])
	return ", ".join(parts)


func _on_craft_pressed(id: String) -> void:
	Crafting.craft(id)


func _on_visibility_changed() -> void:
	if visible:
		_refresh()  # gold and materials can change while the window is closed


func _refresh() -> void:
	_material_values[Crafting.GOLD_ID].text = str(Globals.player_gold_amount)
	for id: String in Crafting.MATERIAL_IDS:
		_material_values[id].text = str(Crafting.get_material(id))

	var backpack_full: bool = PlayerInventory.items.size() >= PlayerInventory.CAPACITY
	for id: String in _craft_buttons:
		var button: Button = _craft_buttons[id]
		var item: Item = PlayerInventory.get_item(id)
		var owned_out: bool = PlayerInventory.owned_count(id) >= Crafting.craft_limit(item)
		button.disabled = not Crafting.can_craft(id)
		button.text = "Owned" if owned_out else "Craft"
		button.add_theme_stylebox_override("disabled",
				_craft_style_owned if owned_out else _craft_style_disabled)
		if owned_out:
			button.add_theme_color_override("font_disabled_color", OWNED_FONT_COLOR)
		else:
			button.remove_theme_color_override("font_disabled_color")
		if not button.disabled:
			button.tooltip_text = ""
		elif owned_out:
			button.tooltip_text = "Already owned"
		elif backpack_full:
			button.tooltip_text = "Inventory full"
		else:
			button.tooltip_text = "Not enough materials"
