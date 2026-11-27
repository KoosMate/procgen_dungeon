extends Node
## Saves character progress at checkpoints. Players resume in town.

signal status_changed()

const SAVE_PATH: String = "user://save_game.json"
const VERSION: int = 1
const HUB_SCENE_PATH: String = "res://src/levels/hub_world.tscn"
const CHECKPOINT_HINT: String = "Saves at dungeon checkpoints and when leaving the Hub."

var has_progress: bool = false
var status_text: String = CHECKPOINT_HINT
var run_active: bool = false
var _path: String = SAVE_PATH
var _enabled: bool = false
var _initialized: bool = false
var _close_popup: PopupPanel
var _paused_before_close: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func initialize(path: String = SAVE_PATH) -> void:
	if _initialized:
		return
	_initialized = true
	_path = path
	get_tree().auto_accept_quit = false
	get_tree().root.close_requested.connect(request_quit)
	load_progress()


func load_progress() -> bool:
	if not _initialized:
		return true
	if FileAccess.file_exists(_path):
		var json: JSON = JSON.new()
		if json.parse(FileAccess.get_file_as_string(_path)) != OK or not _valid_save(json.data):
			_enabled = false
			_report_error("Save could not be loaded. Progress will not be saved; original file preserved.")
			return false
		_restore(json.data)
		has_progress = true
	_enabled = true
	status_text = CHECKPOINT_HINT
	status_changed.emit()
	return true


func begin_dungeon() -> bool:
	if run_active:
		return true
	if not _save_checkpoint():
		return false
	run_active = true
	return true


## A confirmed portal return saves progress made during the run.
func return_from_dungeon() -> bool:
	if not run_active:
		return true
	if not _save_checkpoint():
		return false
	run_active = false
	return true


func _save_checkpoint() -> bool:
	# Direct test scenes leave saving uninitialized.
	if _initialized:
		if not _enabled or not _write_snapshot(_snapshot()):
			return false
	has_progress = _initialized
	status_text = CHECKPOINT_HINT
	status_changed.emit()
	return true


func is_in_hub() -> bool:
	var scene: Node = get_tree().current_scene
	return not run_active and scene != null and scene.scene_file_path == HUB_SCENE_PATH


## A failed town save cancels the exit so the player can retry.
func prepare_to_leave() -> bool:
	return not is_in_hub() or _save_checkpoint()


func quit_game(popup: PopupPanel) -> void:
	if not prepare_to_leave():
		popup.label_text = status_text + "\nExit canceled. Resolve the save error and try again."
		return
	get_tree().quit()


func quit_message(action: String) -> String:
	var message: String = "Are you sure you want to %s?" % action
	if is_in_hub():
		message += "\nYour progress will be saved."
	elif run_active:
		message += "\nYou will lose progress since the last checkpoint."
	return message


func request_quit() -> void:
	if _close_popup == null:
		_close_popup = load("res://src/ui/popup_areyousure.tscn").instantiate() as PopupPanel
		add_child(_close_popup)
		_close_popup.exclusive = true
		_close_popup.yes_pressed.connect(func() -> void: quit_game(_close_popup))
		_close_popup.close_requested.connect(_cancel_window_close)
	if _close_popup.visible:
		return
	_paused_before_close = get_tree().paused
	get_tree().paused = true
	_close_popup.label_text = quit_message("quit the game")
	_close_popup.popup_centered()


func _cancel_window_close() -> void:
	_close_popup.hide()
	get_tree().paused = _paused_before_close


## Write the fresh character first so a failed reset keeps current progress.
## A reset skips developer starter items.
func reset_progress() -> bool:
	var equipment: Dictionary = {}
	for slot: String in PlayerInventory.SLOT_ACCEPTS:
		equipment[slot] = ""
	var materials: Dictionary = {}
	for id: String in Crafting.MATERIAL_IDS:
		materials[id] = 0
	var fresh: Dictionary = {
		"version": VERSION,
		"gold": 0,
		"materials": materials,
		"inventory": [PlayerInventory.STARTER_WEAPON_ID],
		"equipment": equipment,
		"potions": PlayerInventory.STARTING_POTIONS,
		"skills": [],
	}
	if not _write_snapshot(fresh):
		return false
	_enabled = false
	_restore(fresh)
	Globals.player_health = Globals.MAX_PLAYER_HEALTH
	Globals.player_speed = Globals.DEFAULT_PLAYER_SPEED
	Globals.pause_menu_active = false
	PlayerInventory.refill_potions()
	DungeonRunConfig.pending = null
	_enabled = true
	_initialized = true
	run_active = false
	has_progress = true
	status_text = "Progress reset. Ready for a new adventure."
	status_changed.emit()
	return true


## Write and close a temporary file before replacing the current save.
func _write_snapshot(data: Dictionary) -> bool:
	var temp_path: String = _path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		_report_error("Could not save progress. Check disk space and folder permissions.")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK or DirAccess.rename_absolute(
			ProjectSettings.globalize_path(temp_path),
			ProjectSettings.globalize_path(_path)) != OK:
		_report_error("Could not replace save file. Previous save preserved.")
		return false
	return true


func _snapshot() -> Dictionary:
	var inventory: Array[String] = []
	for item: Item in PlayerInventory.items:
		inventory.append(item.id)
	var equipment: Dictionary = {}
	for slot: String in PlayerInventory.SLOT_ACCEPTS:
		var item: Item = PlayerInventory.equipment.get(slot)
		equipment[slot] = item.id if item != null else ""
	return {
		"version": VERSION,
		"gold": Globals.player_gold_amount,
		"materials": Crafting.materials.duplicate(),
		"inventory": inventory,
		"equipment": equipment,
		"potions": PlayerInventory.potions,
		"skills": SkillTree.unlocked_ids(),
	}


func _valid_save(data: Variant) -> bool:
	if data is not Dictionary or data.get("version") != VERSION:
		return false
	if not _valid_count(data.get("gold"), Globals.MAX_GOLD_AMOUNT):
		return false
	if not _valid_count(data.get("potions"), PlayerInventory.MAX_POTIONS):
		return false
	var materials: Variant = data.get("materials")
	if materials is not Dictionary or materials.size() != Crafting.MATERIAL_IDS.size():
		return false
	for id: String in Crafting.MATERIAL_IDS:
		if not _valid_count(materials.get(id), Crafting.MAX_MATERIAL_AMOUNT):
			return false
	var inventory: Variant = data.get("inventory")
	if inventory is not Array or inventory.size() > PlayerInventory.CAPACITY:
		return false
	for id: Variant in inventory:
		if _saved_item(id) == null:
			return false
	var equipment: Variant = data.get("equipment")
	if equipment is not Dictionary or equipment.size() != PlayerInventory.SLOT_ACCEPTS.size():
		return false
	for slot: String in PlayerInventory.SLOT_ACCEPTS:
		var id: Variant = equipment.get(slot)
		if id is String and id.is_empty():
			continue
		var item: Item = _saved_item(id)
		if item == null or item.equip_slot != PlayerInventory.SLOT_ACCEPTS[slot]:
			return false
	var skills: Variant = data.get("skills")
	if skills is not Array:
		return false
	var seen: Dictionary = {}
	for id: Variant in skills:
		if id is not String or SkillTree.get_skill(id) == null or seen.has(id):
			return false
		seen[id] = true
	for id: String in seen:
		var prerequisite: String = SkillTree.get_skill(id).requires
		if not prerequisite.is_empty() and not seen.has(prerequisite):
			return false
	return true


func _valid_count(value: Variant, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) \
			and value >= 0 and value <= maximum and float(value) == floorf(float(value))


func _saved_item(id: Variant) -> Item:
	if id is not String or id == PlayerInventory.POTION_ITEM_ID:
		return null
	return PlayerInventory.get_item(id)


func _restore(data: Dictionary) -> void:
	Globals.player_gold_amount = int(data["gold"])
	for id: String in Crafting.MATERIAL_IDS:
		Crafting.materials[id] = int(data["materials"][id])
	Crafting.materials_changed.emit()
	PlayerInventory.items.clear()
	for id: String in data["inventory"]:
		PlayerInventory.items.append(PlayerInventory.get_item(id).duplicate() as Item)
	for slot: String in PlayerInventory.SLOT_ACCEPTS:
		var id: String = data["equipment"][slot]
		PlayerInventory.equipment[slot] = null if id.is_empty() else PlayerInventory.get_item(id).duplicate()
	PlayerInventory.potions = int(data["potions"])
	PlayerInventory.changed.emit()
	SkillTree.restore_unlocks(data["skills"])


func _report_error(message: String) -> void:
	status_text = message
	push_warning("SaveGame: %s (%s)" % [message, _path])
	status_changed.emit()
