extends Control
## Build the skill tree from the loaded definitions.

const NODE_MIN_SIZE: Vector2 = Vector2(190, 76)
const COLUMN_SEPARATION: int = 8
const BRANCH_TITLE_FONT_SIZE: int = 22
const BRANCH_PROGRESS_FONT_SIZE: int = 13
const COLUMN_PADDING: float = 16.0
const TITLE_RULE_HEIGHT: float = 1.0
## Connect each skill to the prerequisite above it.
const CONNECTOR_SIZE: Vector2 = Vector2(2, 18)
const UNLOCKED_FONT_COLOR: Color = GlassStyles.GOLDEN_FONT_COLOR
const SECONDARY_FONT_COLOR: Color = Color(0.67, 0.64, 0.56, 1)

const BRANCH_ACCENTS: Dictionary[String, Color] = {
	"offense": Color(0.69, 0.31, 0.22, 1),
	"defense": Color(0.36, 0.56, 0.65, 1),
	"mobility": Color(0.48, 0.60, 0.31, 1),
}
const BRANCH_BACKGROUNDS: Dictionary[String, Color] = {
	"offense": Color(0.19, 0.12, 0.10, 1),
	"defense": Color(0.10, 0.145, 0.17, 1),
	"mobility": Color(0.12, 0.155, 0.105, 1),
}
const BRANCH_HOVER_BACKGROUNDS: Dictionary[String, Color] = {
	"offense": Color(0.28, 0.155, 0.12, 1),
	"defense": Color(0.13, 0.21, 0.25, 1),
	"mobility": Color(0.17, 0.22, 0.12, 1),
}

var _style_unlocked: StyleBoxFlat = GlassStyles.golden()

var _skill_buttons: Dictionary[String, Button] = {}
var _skill_locked_styles: Dictionary[String, StyleBoxFlat] = {}
var _connectors: Dictionary[String, ColorRect] = {}  # child skill id -> line above it
var _branch_progress_labels: Dictionary[String, Label] = {}

@onready var gold_label: Label = $VBoxContainer/Skills/PanelContainer/VBoxContainer/MarginContainer/VBoxContainer/GoldDisplay/GoldLabel
@onready var branches: HBoxContainer = $VBoxContainer/Skills/PanelContainer/VBoxContainer/MarginContainer/VBoxContainer/Branches


func _ready() -> void:
	gold_label.add_theme_color_override("font_color", UNLOCKED_FONT_COLOR)
	_build_columns()
	SkillTree.skills_changed.connect(_refresh)
	Globals.player_gold_amount_changed.connect(_refresh.unbind(1))
	visibility_changed.connect(_on_visibility_changed)
	_refresh()


func _build_columns() -> void:
	for branch: String in SkillTree.BRANCH_NAMES:
		branches.add_child(_make_branch_column(branch))


func _make_branch_column(branch: String) -> PanelContainer:
	var accent: Color = BRANCH_ACCENTS[branch]
	var title: Label = Label.new()
	title.text = SkillTree.BRANCH_NAMES[branch]
	title.theme_type_variation = &"GlassLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", BRANCH_TITLE_FONT_SIZE)
	title.add_theme_color_override("font_color", accent)

	var progress: Label = Label.new()
	progress.theme_type_variation = &"GlassLabel"
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress.add_theme_font_size_override("font_size", BRANCH_PROGRESS_FONT_SIZE)
	progress.add_theme_color_override("font_color", SECONDARY_FONT_COLOR)
	_branch_progress_labels[branch] = progress

	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size = Vector2(0, TITLE_RULE_HEIGHT)
	rule.color = accent

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", COLUMN_SEPARATION)
	# Keep branch headings aligned when the columns differ in height.
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(title)
	column.add_child(progress)
	column.add_child(rule)
	for skill: Skill in SkillTree.skill_definitions():
		if skill.branch != branch:
			continue
		if not skill.requires.is_empty():
			column.add_child(_make_connector(skill.id, branch))
		column.add_child(_make_skill_button(skill))

	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", GlassStyles.panel(
			BRANCH_BACKGROUNDS[branch].darkened(0.32), accent.darkened(0.22),
			COLUMN_PADDING))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(column)
	return frame


func _make_connector(skill_id: String, branch: String) -> CenterContainer:
	var line: ColorRect = ColorRect.new()
	line.custom_minimum_size = CONNECTOR_SIZE
	line.color = BRANCH_ACCENTS[branch].darkened(0.55)
	_connectors[skill_id] = line
	var center: CenterContainer = CenterContainer.new()
	center.add_child(line)
	return center


func _make_skill_button(skill: Skill) -> Button:
	var button: Button = Button.new()
	button.text = _button_text(skill)
	button.custom_minimum_size = NODE_MIN_SIZE
	button.add_theme_stylebox_override("normal", GlassStyles.glass(
			BRANCH_BACKGROUNDS[skill.branch], BRANCH_ACCENTS[skill.branch].darkened(0.2)))
	button.add_theme_stylebox_override("hover", GlassStyles.glass(
			BRANCH_HOVER_BACKGROUNDS[skill.branch], BRANCH_ACCENTS[skill.branch]))
	button.add_theme_stylebox_override("pressed", GlassStyles.glass(
			BRANCH_BACKGROUNDS[skill.branch].darkened(0.28),
			BRANCH_ACCENTS[skill.branch].darkened(0.18)))
	button.add_theme_stylebox_override("focus", GlassStyles.focus(
			BRANCH_ACCENTS[skill.branch]))
	_skill_locked_styles[skill.id] = GlassStyles.glass(
			BRANCH_BACKGROUNDS[skill.branch].darkened(0.30),
			BRANCH_ACCENTS[skill.branch].darkened(0.56))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_on_skill_pressed.bind(skill.id))
	RichTooltip.attach(button)
	_skill_buttons[skill.id] = button
	return button


func _button_text(skill: Skill) -> String:
	return "%s\n%s  |  %d Gold" % [skill.name, skill.bonus_summary(), skill.cost]


func _on_skill_pressed(id: String) -> void:
	SkillTree.unlock(id)


func _on_visibility_changed() -> void:
	if visible:
		_refresh()  # gold can change while the window is closed


func _refresh() -> void:
	gold_label.text = "Available Gold: %d" % Globals.player_gold_amount

	for id: String in _skill_buttons:
		var button: Button = _skill_buttons[id]
		var skill: Skill = SkillTree.get_skill(id)
		var unlocked: bool = SkillTree.is_unlocked(id)
		button.disabled = not SkillTree.can_unlock(id)
		if unlocked:
			button.text = "%s\n%s  |  MASTERED" % [skill.name, skill.bonus_summary()]
			button.add_theme_color_override("font_disabled_color", UNLOCKED_FONT_COLOR)
		else:
			button.text = _button_text(skill)
			button.remove_theme_color_override("font_disabled_color")
		button.add_theme_stylebox_override("disabled", _style_unlocked if unlocked \
				else _skill_locked_styles[id])
		button.tooltip_text = _tooltip_text(skill, unlocked)

	for id: String in _connectors:
		var accent: Color = BRANCH_ACCENTS[SkillTree.get_skill(id).branch]
		_connectors[id].color = accent if SkillTree.is_unlocked(id) \
				else accent.darkened(0.55)

	_refresh_branch_progress()


func _refresh_branch_progress() -> void:
	for branch: String in SkillTree.BRANCH_NAMES:
		var unlocked_count: int = 0
		var total_count: int = 0
		for skill: Skill in SkillTree.skill_definitions():
			if skill.branch != branch:
				continue
			total_count += 1
			if SkillTree.is_unlocked(skill.id):
				unlocked_count += 1
		var progress: Label = _branch_progress_labels[branch]
		progress.text = "%d / %d MASTERED" % [unlocked_count, total_count]
		progress.add_theme_color_override("font_color",
				BRANCH_ACCENTS[branch] if unlocked_count == total_count
				else SECONDARY_FONT_COLOR)


func _tooltip_text(skill: Skill, unlocked: bool) -> String:
	var text: String = skill.tooltip()
	if unlocked:
		return text + "\n\nUnlocked"
	if not skill.requires.is_empty() and not SkillTree.is_unlocked(skill.requires):
		return text + "\n\nRequires %s" % SkillTree.get_skill(skill.requires).name
	if Globals.player_gold_amount < skill.cost:
		return text + "\n\nNot enough gold"
	return text
