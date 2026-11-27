class_name CloseButton
extends Button
## Compact close button shared by pause windows.

const NATURAL_SIZE: Vector2 = Vector2(48, 48)
const RIM_WIDTH: int = 2
const GLYPH_SIZE: float = 0.36
const GLYPH_WIDTH: float = 2.5

const PANE_NORMAL: Color = GlassStyles.BUTTON_BG
const PANE_HOVER: Color = GlassStyles.BUTTON_HOVER_BG
const PANE_PRESSED: Color = GlassStyles.BUTTON_PRESSED_BG
const PANE_DISABLED: Color = Color(0.16, 0.155, 0.135, 1)

const RIM_NORMAL: Color = GlassStyles.BUTTON_BORDER
const RIM_HOVER: Color = GlassStyles.BUTTON_HOVER_BORDER
const RIM_PRESSED: Color = GlassStyles.BUTTON_PRESSED_BORDER
const RIM_DISABLED: Color = Color(0.49, 0.42, 0.29, 1)

const GLYPH_NORMAL: Color = Color(0.89, 0.85, 0.75, 1)
const GLYPH_HOVER: Color = Color(1, 0.94, 0.84, 1)
const GLYPH_PRESSED: Color = Color(0.96, 0.88, 0.74, 0.9)
const GLYPH_DISABLED: Color = Color(0.67, 0.64, 0.56, 1)

var _pane: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	# Use the custom X's size instead of the themed text button's minimum.
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = NATURAL_SIZE

	# Keep this pointer-only button out of the window's focus order.
	focus_mode = Control.FOCUS_NONE

	_pane.set_border_width_all(RIM_WIDTH)

	# Use only the frame painted in _draw().
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())

	for changed: StringName in [&"mouse_entered", &"mouse_exited", &"button_down",
			&"button_up"]:
		connect(changed, queue_redraw)


func _draw() -> void:
	var pane_color: Color = PANE_NORMAL
	var rim_color: Color = RIM_NORMAL
	var glyph_color: Color = GLYPH_NORMAL
	var pressed_look: bool = false

	match get_draw_mode():
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			pane_color = PANE_PRESSED
			rim_color = RIM_PRESSED
			glyph_color = GLYPH_PRESSED
			pressed_look = true
		DRAW_HOVER:
			pane_color = PANE_HOVER
			rim_color = RIM_HOVER
			glyph_color = GLYPH_HOVER
		DRAW_DISABLED:
			pane_color = PANE_DISABLED
			rim_color = RIM_DISABLED
			glyph_color = GLYPH_DISABLED

	var body: Rect2 = Rect2(Vector2.ZERO, size)
	if pressed_look:  # sink the whole button by a pixel while it is held
		body.position.y += 1.0
		body.size.y -= 1.0

	_pane.bg_color = pane_color
	_pane.border_color = rim_color
	_pane.draw(get_canvas_item(), body)

	var center: Vector2 = body.get_center()
	var arm: Vector2 = Vector2.ONE * minf(body.size.x, body.size.y) * GLYPH_SIZE * 0.5
	draw_line(center - arm, center + arm, glyph_color, GLYPH_WIDTH, true)
	draw_line(center + Vector2(arm.x, -arm.y), center + Vector2(-arm.x, arm.y),
			glyph_color, GLYPH_WIDTH, true)
