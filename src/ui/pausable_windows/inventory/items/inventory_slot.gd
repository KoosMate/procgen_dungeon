class_name InventorySlot
extends PanelContainer
## Equip and backpack slots share the same click and display code.

signal clicked(slot: InventorySlot)
signal double_clicked(slot: InventorySlot)

const REJECT_TINT: Color = Color(1.5, 0.4, 0.4)
const EMPTY_EQUIPMENT_SLOT_TEXTURE: Texture2D = preload(
	"res://graphics/ui/inventory_items/empty_equipment_slot.png"
)

const TIER_COLORS: Dictionary = {
	Item.Tier.WOODEN: Color(0.55, 0.36, 0.19),
	Item.Tier.COPPER: Color(0.8, 0.45, 0.19),
	Item.Tier.SILVER: Color(0.78, 0.8, 0.84),
	Item.Tier.GOLDEN: Color(0.95, 0.75, 0.22),
}
const SELECTED_COLOR: Color = GlassStyles.GOLDEN_FONT_COLOR
const SELECTED_FILL: Color = Color(0.32, 0.275, 0.18, 1)
const HOVER_FILL: Color = GlassStyles.BUTTON_HOVER_BG
const SLOT_FILL: Color = Color(0.10, 0.095, 0.08, 1)
const SLOT_BORDER: Color = GlassStyles.PANEL_BORDER

## Backpack index this slot displays, or -1 for equipment slots.
var index: int = -1
## Equipment slot id (see PlayerInventory.SLOT_ACCEPTS), or "" for backpack slots.
var slot_id: String = ""
var item: Item = null

var _selected: bool = false
var _hovered: bool = false

# Include icons from inherited scenes.
@onready var _icon: TextureRect = find_child("ItemIcon", true, false)
@onready var _background: TextureRect = find_child("BG", true, false)
var _slot_hint_texture: Texture2D


func _ready() -> void:
	_slot_hint_texture = _background.texture
	for child: Node in find_children("*", "TextureRect", true, false):
		(child as TextureRect).mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_update_frame()


func _gui_input(event: InputEvent) -> void:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed \
			or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse_event.double_click:
		double_clicked.emit(self)
	else:
		clicked.emit(self)


func display(new_item: Item) -> void:
	item = new_item
	mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if item != null else Control.CURSOR_ARROW
	)
	_icon.texture = item.icon if item != null else null
	if not slot_id.is_empty():
		_background.texture = (
			EMPTY_EQUIPMENT_SLOT_TEXTURE if item != null else _slot_hint_texture
		)
	tooltip_text = _item_tooltip()
	_update_frame()


## Compare backpack items against compatible equipped gear.
func _item_tooltip() -> String:
	if item == null:
		return ""
	if not slot_id.is_empty():
		return item.tooltip()
	for equipped: Item in PlayerInventory.equipment.values():
		if equipped != null and equipped.equip_slot == item.equip_slot:
			return item.tooltip(equipped)
	return item.tooltip()


func _make_custom_tooltip(for_text: String) -> Object:
	if item == null or for_text.is_empty():
		return null
	return RichTooltip.build(for_text)


func set_selected(selected: bool) -> void:
	_selected = selected
	_update_frame()


func flash_reject() -> void:
	modulate = REJECT_TINT
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.25)


func _on_mouse_entered() -> void:
	_hovered = true
	_update_frame()


func _on_mouse_exited() -> void:
	_hovered = false
	_update_frame()


func _update_frame() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	# Draw borders over the edge so changing their width keeps the icon still.
	style.content_margin_left = 0.0
	style.content_margin_top = 0.0
	style.content_margin_right = 0.0
	style.content_margin_bottom = 0.0
	style.set_corner_radius_all(0)

	if _selected:
		style.bg_color = SELECTED_FILL
	elif _hovered:
		style.bg_color = HOVER_FILL
	else:
		style.bg_color = SLOT_FILL

	var border: Color = SLOT_BORDER
	if _selected:
		border = SELECTED_COLOR
	elif item != null:
		border = TIER_COLORS.get(item.tier, Color.TRANSPARENT)
	style.set_border_width_all(3 if _selected else 2 if item != null else 1)
	style.border_color = border

	add_theme_stylebox_override("panel", style)
