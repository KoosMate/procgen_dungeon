extends Control
## Updates the inventory display and handles clicks to equip or unequip gear.

const SLOT_ID_BY_NODE: Dictionary = {
	"SwordSlot": "sword",
	"HelmetSlot": "helmet",
	"ChestSlot": "chest",
	"RingSlot": "ring",
	"LegSlot": "leg",
	"Ring2Slot": "ring2",
	"AmuletSlot": "necklace",
	"FeetSlot": "feet",
}

const STATUS_SEPARATION: int = 8
const HEALTH_BAR_HEIGHT: int = 10
const STAT_PUNCH_SCALE: float = 1.18
const STAT_PUNCH_TINT: Color = Color(1.7, 1.7, 1.7)
const STAT_PUNCH_TIME: float = 0.22
const NO_SKILLS_FONT_COLOR: Color = Color(1, 1, 1, 0.5)
const SKILL_ROW_SEPARATION: int = 10
const SKILL_BONUS_FONT_COLOR: Color = GlassStyles.GOLDEN_FONT_COLOR
const ACTIVE_TAB_FONT_COLOR: Color = GlassStyles.GOLDEN_FONT_COLOR

var _tab_style_normal: StyleBoxFlat = GlassStyles.glass(
		Color(0.14, 0.135, 0.115, 1), Color(0.49, 0.42, 0.29, 1))
var _tab_style_hover: StyleBoxFlat = GlassStyles.glass(
		Color(0.29, 0.265, 0.20, 1), Color(0.76, 0.65, 0.43, 1))
var _tab_style_pressed: StyleBoxFlat = GlassStyles.glass(
		Color(0.10, 0.095, 0.08, 1), Color(0.49, 0.42, 0.29, 1))
var _tab_style_active: StyleBoxFlat = GlassStyles.glass(
		Color(0.32, 0.275, 0.18, 1), Color(0.76, 0.65, 0.43, 1))
var _tab_style_focus: StyleBoxFlat = GlassStyles.focus()

var _skill_card_style: StyleBoxFlat = GlassStyles.glass(
		GlassStyles.BUTTON_BG, GlassStyles.BUTTON_BORDER)
var _skill_card_style_hover: StyleBoxFlat = GlassStyles.glass(
		GlassStyles.BUTTON_HOVER_BG, GlassStyles.BUTTON_HOVER_BORDER)

var _selected: InventorySlot = null
var _item_slots: Array[InventorySlot] = []
var _equip_slots: Dictionary = {}  # slot id -> InventorySlot

var _health_bar: ProgressBar
var _health_value: Label
var _damage_value: Label
var _armor_value: Label
var _gold_value: Label
var _material_values: Dictionary[String, Label] = {}  # material id -> value label
var _skill_rows: Array[Control] = []
var _stat_punches: Dictionary[Label, Tween] = {}

@onready var item_grid: GridContainer = $VBoxContainer/HBoxContainer/Items/PanelContainer/VBoxContainer/MarginContainer/GridContainer
@onready var equipment_grid: GridContainer = $VBoxContainer/HBoxContainer/Equipment/PanelContainer/VBoxContainer/MarginContainer2/Slots
@onready var status_vbox: VBoxContainer = $VBoxContainer/HBoxContainer/Status/PanelContainer/VBoxContainer/MarginContainer/VBoxContainer
@onready var skills_vbox: VBoxContainer = $VBoxContainer/Skills/PanelContainer/VBoxContainer/MarginContainer/VBoxContainer

# Show one page at a time to fit the smaller viewport.
@onready var inventory_page: HBoxContainer = $VBoxContainer/HBoxContainer
@onready var skills_page: MarginContainer = $VBoxContainer/Skills
@onready var inventory_tab: Button = $VBoxContainer/TabBar/InventoryTab
@onready var skills_tab: Button = $VBoxContainer/TabBar/SkillsTab


func _ready() -> void:
	var index: int = 0
	for child: Node in item_grid.get_children():
		var slot: InventorySlot = child as InventorySlot
		slot.index = index
		index += 1
		slot.clicked.connect(_on_item_slot_clicked)
		slot.double_clicked.connect(_on_item_slot_double_clicked)
		_item_slots.append(slot)

	for child: Node in equipment_grid.get_children():
		var slot: InventorySlot = child as InventorySlot
		if slot == null:
			continue  # spacer keeping the slots aligned with the body art
		if not SLOT_ID_BY_NODE.has(str(child.name)):
			push_warning("Equipment slot node has no slot id mapping: " + str(child.name))
			continue
		slot.slot_id = SLOT_ID_BY_NODE[str(child.name)]
		slot.clicked.connect(_on_equip_slot_clicked)
		_equip_slots[slot.slot_id] = slot

	_build_status_rows()
	_build_skills_panel()
	_refresh_skill_rows()
	_setup_tabs()

	PlayerInventory.changed.connect(_refresh.bind(true))
	SkillTree.skills_changed.connect(_refresh)
	SkillTree.skills_changed.connect(_refresh_skill_rows)
	visibility_changed.connect(_on_visibility_changed)
	_refresh()


func _setup_tabs() -> void:
	for tab: Button in [inventory_tab, skills_tab]:
		tab.add_theme_stylebox_override("normal", _tab_style_normal)
		tab.add_theme_stylebox_override("hover", _tab_style_hover)
		tab.add_theme_stylebox_override("pressed", _tab_style_pressed)
		tab.add_theme_stylebox_override("disabled", _tab_style_active)
		tab.add_theme_stylebox_override("focus", _tab_style_focus)
		tab.add_theme_color_override("font_disabled_color", ACTIVE_TAB_FONT_COLOR)
	inventory_tab.pressed.connect(_show_page.bind(false))
	skills_tab.pressed.connect(_show_page.bind(true))
	_show_page(false)


func _show_page(show_skills: bool) -> void:
	inventory_page.visible = not show_skills
	skills_page.visible = show_skills
	inventory_tab.disabled = not show_skills
	skills_tab.disabled = show_skills


func _build_status_rows() -> void:
	status_vbox.add_theme_constant_override("separation", STATUS_SEPARATION)
	status_vbox.add_child(HSeparator.new())

	_health_value = _add_stat_row("Health")

	_health_bar = ProgressBar.new()
	_health_bar.theme_type_variation = &"HealthBar"
	_health_bar.max_value = Globals.MAX_PLAYER_HEALTH
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(0, HEALTH_BAR_HEIGHT)
	status_vbox.add_child(_health_bar)

	_damage_value = _add_stat_row("Damage")
	_armor_value = _add_stat_row("Armor")

	status_vbox.add_child(HSeparator.new())
	_gold_value = _add_stat_row("Gold")
	for id: String in Crafting.MATERIAL_IDS:
		_material_values[id] = _add_stat_row(Crafting.MATERIAL_NAMES[id])


func _build_skills_panel() -> void:
	skills_vbox.add_theme_constant_override("separation", SKILL_ROW_SEPARATION)
	skills_vbox.add_child(HSeparator.new())


func _add_stat_row(row_name: String) -> Label:
	var value_label: Label = GlassStyles.add_value_row(status_vbox, row_name)
	value_label.resized.connect(_center_stat_pivot.bind(value_label))
	return value_label


func _on_visibility_changed() -> void:
	_clear_selection()
	if visible:
		_show_page(false)  # always reopen on the inventory page
		_refresh()  # health and gold can change while the window is closed


func _on_item_slot_clicked(slot: InventorySlot) -> void:
	if slot == _selected:
		_clear_selection()
		return
	if slot.item == null:
		return
	_clear_selection()
	_selected = slot
	slot.set_selected(true)


func _on_item_slot_double_clicked(slot: InventorySlot) -> void:
	if slot.item == null:
		return
	_clear_selection()  # the first click of the double-click selected the slot
	var target_id: String = _auto_equip_slot_id(slot.item)
	if target_id.is_empty() or not PlayerInventory.equip(slot.index, target_id):
		slot.flash_reject()


## Prefer a free compatible slot, especially for a second ring.
func _auto_equip_slot_id(item: Item) -> String:
	var first_match: String = ""
	for slot_id: String in PlayerInventory.SLOT_ACCEPTS:
		if PlayerInventory.SLOT_ACCEPTS[slot_id] != item.equip_slot:
			continue
		if PlayerInventory.equipment[slot_id] == null:
			return slot_id
		if first_match.is_empty():
			first_match = slot_id
	return first_match


func _on_equip_slot_clicked(slot: InventorySlot) -> void:
	if _selected != null:
		if PlayerInventory.equip(_selected.index, slot.slot_id):
			_clear_selection()  # the changed signal refreshes the slots
		else:
			slot.flash_reject()
	elif slot.item != null and not PlayerInventory.unequip(slot.slot_id):
		slot.flash_reject()  # backpack is full


func _clear_selection() -> void:
	if _selected != null:
		_selected.set_selected(false)
	_selected = null


func _refresh(animate_equipment_stats: bool = false) -> void:
	for slot: InventorySlot in _item_slots:
		var shown: Item = null
		if slot.index < PlayerInventory.items.size():
			shown = PlayerInventory.items[slot.index]
		slot.display(shown)

	for slot_id: String in _equip_slots:
		var slot: InventorySlot = _equip_slots[slot_id]
		slot.display(PlayerInventory.equipment[slot_id])

	_health_value.text = "%d / %d" % [Globals.player_health, Globals.MAX_PLAYER_HEALTH]
	_health_bar.value = Globals.player_health
	_set_stat_value(_damage_value, PlayerInventory.total_damage(), animate_equipment_stats)
	var armor: int = PlayerInventory.total_armor()
	_set_stat_value(_armor_value, armor, animate_equipment_stats)
	_armor_value.tooltip_text = "Reduces incoming damage by %.0f%% before armor piercing." % (
			100.0 * CombatBalance.armor_reduction(armor))
	_gold_value.text = str(Globals.player_gold_amount)
	for id: String in _material_values:
		_material_values[id].text = str(Crafting.get_material(id))

	if _selected != null and _selected.item == null:
		_clear_selection()


## Animate a combat stat only when its value changes.
func _set_stat_value(label: Label, value: int, animate: bool) -> void:
	var new_text: String = str(value)
	var changed: bool = not label.text.is_empty() and label.text != new_text
	label.text = new_text
	if animate and changed:
		_punch_stat_value(label)


func _center_stat_pivot(label: Label) -> void:
	label.pivot_offset = label.size * 0.5


## Keep stat tweens running while the inventory is open.
func _punch_stat_value(label: Label) -> void:
	var previous: Tween = _stat_punches.get(label)
	if previous != null and previous.is_valid():
		previous.kill()
	_center_stat_pivot(label)
	label.scale = Vector2.ONE * STAT_PUNCH_SCALE
	label.modulate = STAT_PUNCH_TINT

	var tween: Tween = create_tween().set_parallel(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(label, "scale", Vector2.ONE, STAT_PUNCH_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate", Color.WHITE, STAT_PUNCH_TIME)
	_stat_punches[label] = tween


func _refresh_skill_rows() -> void:
	for row: Control in _skill_rows:
		skills_vbox.remove_child(row)
		row.queue_free()
	_skill_rows.clear()

	for skill: Skill in SkillTree.skill_definitions():
		if not SkillTree.is_unlocked(skill.id):
			continue
		var card: PanelContainer = _make_skill_card(skill)
		skills_vbox.add_child(card)
		_skill_rows.append(card)

	if _skill_rows.is_empty():
		var row: Label = Label.new()
		row.text = "None yet"
		row.theme_type_variation = &"GlassLabel"
		row.add_theme_color_override("font_color", NO_SKILLS_FONT_COLOR)
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skills_vbox.add_child(row)
		_skill_rows.append(row)


func _make_skill_card(skill: Skill) -> PanelContainer:
	var name_label: Label = Label.new()
	name_label.text = skill.name
	name_label.theme_type_variation = &"GlassLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bonus_label: Label = Label.new()
	bonus_label.text = skill.bonus_summary()
	bonus_label.theme_type_variation = &"GlassLabel"
	bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bonus_label.add_theme_color_override("font_color", SKILL_BONUS_FONT_COLOR)
	bonus_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_label)
	row.add_child(bonus_label)

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _skill_card_style)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = skill.tooltip()
	card.add_child(row)
	# Attach the tooltip script before connecting hover signals.
	RichTooltip.attach(card)
	card.mouse_entered.connect(_on_skill_card_hover.bind(card, true))
	card.mouse_exited.connect(_on_skill_card_hover.bind(card, false))
	return card


func _on_skill_card_hover(card: PanelContainer, hovered: bool) -> void:
	card.add_theme_stylebox_override("panel",
			_skill_card_style_hover if hovered else _skill_card_style)
