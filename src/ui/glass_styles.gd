class_name GlassStyles
extends RefCounted
## Shared styles for menus built in code.

const GOLDEN_FONT_COLOR: Color = Color(0.76, 0.65, 0.43, 1)

const PANEL_BG: Color = Color(0.14, 0.135, 0.115, 1)
const PANEL_BORDER: Color = Color(0.49, 0.42, 0.29, 1)
const BUTTON_BG: Color = Color(0.19, 0.18, 0.15, 1)
const BUTTON_BORDER: Color = Color(0.49, 0.42, 0.29, 1)
const BUTTON_HOVER_BG: Color = Color(0.29, 0.265, 0.20, 1)
const BUTTON_HOVER_BORDER: Color = Color(0.76, 0.65, 0.43, 1)
const BUTTON_PRESSED_BG: Color = Color(0.10, 0.095, 0.08, 1)
const BUTTON_PRESSED_BORDER: Color = Color(0.49, 0.42, 0.29, 1)


static func glass(bg: Color, border: Color,
		h_margin: float = 14.0, v_margin: float = 6.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.content_margin_left = h_margin
	style.content_margin_right = h_margin
	style.content_margin_top = v_margin
	style.content_margin_bottom = v_margin
	style.bg_color = Color(bg, 1.0)
	style.set_border_width_all(2)
	style.border_color = Color(border, 1.0)
	style.set_corner_radius_all(0)
	return style


static func panel(bg: Color, border: Color, padding: float) -> StyleBoxFlat:
	return glass(bg, border, padding, padding)


## Use a border over the existing fill.
static func focus(border: Color = Color(0.76, 0.65, 0.43, 1),
		h_margin: float = 14.0, v_margin: float = 6.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = glass(Color.TRANSPARENT, border, h_margin, v_margin)
	style.draw_center = false
	return style


static func button_normal() -> StyleBoxFlat:
	return glass(BUTTON_BG, BUTTON_BORDER)


static func button_hover() -> StyleBoxFlat:
	return glass(BUTTON_HOVER_BG, BUTTON_HOVER_BORDER)


static func button_pressed() -> StyleBoxFlat:
	return glass(BUTTON_PRESSED_BG, BUTTON_PRESSED_BORDER)


static func button_disabled() -> StyleBoxFlat:
	return glass(Color(0.16, 0.155, 0.135, 1), Color(0.49, 0.42, 0.29, 1))


static func golden() -> StyleBoxFlat:
	return glass(Color(0.32, 0.275, 0.18, 1), Color(0.49, 0.42, 0.29, 1))


static func wire_menu_buttons(container: Control) -> void:
	for child: Node in container.get_children():
		if child is Button and not child.disabled:
			child.mouse_entered.connect(child.grab_focus)
			Utils.wire_menu_button(child)


static func add_value_row(container: Control, title: String) -> Label:
	var name_label: Label = Label.new()
	name_label.text = title
	name_label.theme_type_variation = &"GlassLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value_label: Label = Label.new()
	value_label.theme_type_variation = &"GlassLabel"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(name_label)
	row.add_child(value_label)
	container.add_child(row)
	return value_label
