extends Node
## Crafting materials wallet and recipe logic. Recipes are the `cost`
## dictionaries parsed from items.json by PlayerInventory; gold lives in
## Globals, every other material in [member materials]. The blacksmith
## dialogue calls [method request_open] to summon the crafting window.

signal materials_changed()
signal open_requested()

const GOLD_ID: String = "gold"
const MATERIAL_IDS: Array[String] = ["wood", "copper_bar", "silver_bar", "golden_bar"]
const MATERIAL_NAMES: Dictionary[String, String] = {
	"wood": "Wood",
	"copper_bar": "Copper Bar",
	"silver_bar": "Silver Bar",
	"golden_bar": "Golden Bar",
}
const MAX_MATERIAL_AMOUNT: int = 999

var materials: Dictionary[String, int] = {}


func _ready() -> void:
	for id: String in MATERIAL_IDS:
		materials[id] = 0
	_seed_materials()


func get_material(id: String) -> int:
	return materials.get(id, 0)


func add_material(id: String, amount: int) -> void:
	if not materials.has(id):
		push_warning("Unknown material id: " + id)
		return
	materials[id] = clampi(materials[id] + amount, 0, MAX_MATERIAL_AMOUNT)
	materials_changed.emit()


## Item definitions craftable at the blacksmith, in items.json order.
func craftable_items() -> Array[Item]:
	var result: Array[Item] = []
	for item: Item in PlayerInventory.item_definitions():
		if not item.cost.is_empty():
			result.append(item)
	return result


## How many copies of an item the player may own: one of everything,
## two of each ring so both ring slots can be filled.
func craft_limit(item: Item) -> int:
	return 2 if item.equip_slot == Item.SlotType.RING else 1


func can_craft(id: String) -> bool:
	var item: Item = PlayerInventory.get_item(id)
	if item == null or item.cost.is_empty():
		return false
	if PlayerInventory.owned_count(id) >= craft_limit(item):
		return false
	if PlayerInventory.items.size() >= PlayerInventory.CAPACITY:
		return false
	for material: String in item.cost:
		var amount: int = item.cost[material]
		if material == GOLD_ID:
			if Globals.player_gold_amount < amount:
				return false
		elif materials.has(material):
			if materials[material] < amount:
				return false
		else:
			push_warning("Item '%s' costs unknown material '%s'" % [id, material])
			return false
	return true


## Deducts the cost and adds the crafted item to the backpack.
func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var item: Item = PlayerInventory.get_item(id)
	for material: String in item.cost:
		if material == GOLD_ID:
			Globals.player_gold_amount -= item.cost[material]
		else:
			materials[material] -= item.cost[material]
	materials_changed.emit()
	return PlayerInventory.add_item(id)


## Called as a `do` mutation from blacksmith.dialogue. Dialogue Manager
## awaits mutations, so this must return immediately; the crafting window
## waits for the balloon to release the pause lock before opening.
func request_open() -> void:
	open_requested.emit()


func _seed_materials() -> void:
	Globals.player_gold_amount += int(DevConfig.get_value("crafting", GOLD_ID, 0))
	for id: String in MATERIAL_IDS:
		add_material(id, int(DevConfig.get_value("crafting", id, 0)))
