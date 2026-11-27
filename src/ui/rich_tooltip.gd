class_name RichTooltip
extends Control
## Render item and skill tooltips with BBCode and padding.

## Autowrapping labels need a width before their text can set the height.
const WIDTH: float = 280.0
const TITLE_FONT_SIZE: int = 20
const BODY_FONT_SIZE: int = 15
const SUBDUED_COLOR: Color = Color(0.78, 0.76, 0.72)

const PADDING_HORIZONTAL: float = 14.0
const PADDING_VERTICAL: float = 10.0
const BACKGROUND_COLOR: Color = GlassStyles.PANEL_BG
const BORDER_COLOR: Color = GlassStyles.PANEL_BORDER


static func title(text: String, suffix: String = "") -> String:
	var line: String = "[font_size=%d][b]%s[/b][/font_size]" % [TITLE_FONT_SIZE, text]
	if not suffix.is_empty():
		line += " [color=#%s]%s[/color]" % [SUBDUED_COLOR.to_html(false), suffix]
	return line


static func build(bbcode: String) -> Control:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.scroll_active = false
	label.custom_minimum_size = Vector2(WIDTH, 0.0)
	label.add_theme_font_size_override("normal_font_size", BODY_FONT_SIZE)
	label.add_theme_font_size_override("bold_font_size", BODY_FONT_SIZE)
	label.text = bbcode

	var panel: PanelContainer = PanelContainer.new()
	panel.theme = preload("res://graphics/themes/main_theme.tres")
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.add_child(label)
	return panel


## Attach only to controls that do not already need their own script.
static func attach(control: Control) -> void:
	control.set_script(RichTooltip)


func _make_custom_tooltip(for_text: String) -> Object:
	return build(for_text)


static func _panel_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND_COLOR
	style.set_border_width_all(1)
	style.border_color = BORDER_COLOR
	style.set_corner_radius_all(0)
	style.content_margin_left = PADDING_HORIZONTAL
	style.content_margin_right = PADDING_HORIZONTAL
	style.content_margin_top = PADDING_VERTICAL
	style.content_margin_bottom = PADDING_VERTICAL
	return style
