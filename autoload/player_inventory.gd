extends Node
## Stores the player's backpack, equipment, and potions across scenes.

signal changed()
signal potions_changed(count: int)
## Alerts the HUD when the player tries to drink from an empty stack.
signal potion_use_refused()

const ITEMS_CONFIG_PATH: String = "res://data/items.json"
const FALLBACK_ICON_PATH: String = "res://graphics/ui/inventory_items/empty.png"
const CAPACITY: int = 20
const STARTER_WEAPON_ID: String = "wooden_sword"

const POTION_ITEM_ID: String = "health_potion"
const STARTING_POTIONS: int = CombatBalance.STARTING_POTIONS
const MAX_POTIONS: int = 99

const BASE_DAMAGE: int = 3
const BASE_ARMOR: int = 1

const SLOT_ACCEPTS: Dictionary = {
	"sword": Item.SlotType.SWORD,
	"helmet": Item.SlotType.HELMET,
	"chest": Item.SlotType.CHEST,
	"leg": Item.SlotType.LEGS,
	"feet": Item.SlotType.FEET,
	"ring": Item.SlotType.RING,
	"ring2": Item.SlotType.RING,
	"necklace": Item.SlotType.NECKLACE,
}

const SLOT_TYPE_BY_NAME: Dictionary = {
	"sword": Item.SlotType.SWORD,
	"helmet": Item.SlotType.HELMET,
	"chest": Item.SlotType.CHEST,
	"legs": Item.SlotType.LEGS,
	"feet": Item.SlotType.FEET,
	"ring": Item.SlotType.RING,
	"necklace": Item.SlotType.NECKLACE,
}
const TIER_BY_NAME: Dictionary = {
	"wooden": Item.Tier.WOODEN,
	"copper": Item.Tier.COPPER,
	"silver": Item.Tier.SILVER,
	"golden": Item.Tier.GOLDEN,
}

var items: Array[Item] = []
var equipment: Dictionary = {}  # slot id -> Item, null when empty

## Potions have their own count outside the backpack.
var potions: int = 0:
	set(value):
		var clamped: int = clampi(value, 0, MAX_POTIONS)
		if clamped == potions:
			return
		potions = clamped
		potions_changed.emit(potions)

## The player scene can override this amount when a level loads.
var potion_heal_amount: int = CombatBalance.POTION_HEAL
var _potion_cooldown_left: float = 0.0

var _defs: Dictionary[String, Item] = {}


func _ready() -> void:
	_load_defs()
	for slot_id: String in SLOT_ACCEPTS:
		equipment[slot_id] = null
	add_item(STARTER_WEAPON_ID)
	potions = STARTING_POTIONS
	_seed_starter_items()


## Returns definitions in the order they appear in items.json.
func item_definitions() -> Array[Item]:
	return _defs.values()


func get_item(id: String) -> Item:
	if not _defs.has(id):
		push_warning("Unknown item id: " + id)
		return null
	return _defs[id]


## Counts both backpack and equipped copies.
func owned_count(id: String) -> int:
	if id == POTION_ITEM_ID:
		return potions
	var count: int = 0
	for item: Item in items:
		if item.id == id:
			count += 1
	for item: Item in equipment.values():
		if item != null and item.id == id:
			count += 1
	return count


func add_item(id: String) -> bool:
	if id == POTION_ITEM_ID:
		if potions >= MAX_POTIONS:
			return false
		potions += 1
		return true
	var item: Item = get_item(id)
	if item == null or items.size() >= CAPACITY:
		return false
	# Each copy is a separate item and shares its icon texture.
	items.append(item.duplicate() as Item)
	changed.emit()
	return true


func _process(delta: float) -> void:
	_potion_cooldown_left = maxf(0.0, _potion_cooldown_left - delta)


func use_potion() -> bool:
	if Globals.player_health <= 0:
		return false
	if potions <= 0:
		potion_use_refused.emit()
		return false
	if Globals.player_health >= Globals.MAX_PLAYER_HEALTH:
		return false
	if _potion_cooldown_left > 0.0:
		return false
	Globals.player_health += potion_heal_amount
	potions -= 1
	_potion_cooldown_left = CombatBalance.POTION_COOLDOWN
	return true


## Tops up potions to the starting count on hub entry.
func refill_potions() -> void:
	potions = maxi(potions, STARTING_POTIONS)
	_potion_cooldown_left = 0.0


func equip(index: int, slot_id: String) -> bool:
	if index < 0 or index >= items.size() or not SLOT_ACCEPTS.has(slot_id):
		return false
	var item: Item = items[index]
	if item.equip_slot != SLOT_ACCEPTS[slot_id]:
		return false

	var previous: Item = equipment[slot_id]
	if previous == null:
		items.remove_at(index)
	else:
		items[index] = previous
	equipment[slot_id] = item
	changed.emit()
	return true


func unequip(slot_id: String) -> bool:
	var item: Item = equipment.get(slot_id)
	if item == null or items.size() >= CAPACITY:
		return false
	equipment[slot_id] = null
	items.append(item)
	changed.emit()
	return true


func total_damage() -> int:
	return BASE_DAMAGE + SkillTree.bonus("damage") + _equipment_bonus("damage")


func total_armor() -> int:
	return BASE_ARMOR + SkillTree.bonus("armor") + _equipment_bonus("armor")


func weapon_attack_speed() -> float:
	var weapon: Weapon = equipment.get("sword") as Weapon
	return maxf(weapon.attack_speed, 0.1) if weapon != null else 1.0


func weapon_armor_pierce() -> int:
	var weapon: Weapon = equipment.get("sword") as Weapon
	return maxi(weapon.armor_pierce, 0) if weapon != null else 0


func _equipment_bonus(stat: String) -> int:
	var total: int = 0
	for item: Item in equipment.values():
		if item is Accessory:
			total += int(item.bonuses.get(stat, 0))
		elif item is Weapon and stat == "damage":
			total += item.damage
		elif item is Armor and stat == "armor":
			total += item.armor
	return total


func _load_defs() -> void:
	var raw: Dictionary = Utils.load_data_json(ITEMS_CONFIG_PATH)
	for id: String in raw:
		var item: Item = _make_item(id, raw[id])
		if item != null:
			_defs[id] = item


func _make_item(id: String, data: Dictionary) -> Item:
	var item: Item
	match str(data.get("type", "")):
		"weapon":
			var weapon: Weapon = Weapon.new()
			weapon.damage = int(data.get("damage", 0))
			weapon.attack_speed = float(data.get("attack_speed", 1.0))
			weapon.armor_pierce = int(data.get("armor_pierce", 0))
			item = weapon
		"armor":
			var armor: Armor = Armor.new()
			armor.armor = int(data.get("armor", 0))
			item = armor
		"accessory":
			var accessory: Accessory = Accessory.new()
			accessory.bonuses = data.get("bonuses", {})
			item = accessory
		_:
			push_warning("Item '%s' has unknown type '%s', skipping" % [id, data.get("type")])
			return null

	var slot_name: String = str(data.get("slot", ""))
	var tier_name: String = str(data.get("tier", ""))
	if not SLOT_TYPE_BY_NAME.has(slot_name) or not TIER_BY_NAME.has(tier_name):
		push_warning("Item '%s' has unknown slot/tier ('%s'/'%s'), skipping"
				% [id, slot_name, tier_name])
		return null
	item.equip_slot = SLOT_TYPE_BY_NAME[slot_name]
	item.tier = TIER_BY_NAME[tier_name]

	item.id = id
	item.name = str(data.get("name", id))
	item.icon = _load_icon(str(data.get("icon", "")))
	var raw_cost: Dictionary = data.get("cost", {})
	for material: String in raw_cost:
		item.cost[material] = int(raw_cost[material])
	return item


func _load_icon(path: String) -> Texture2D:
	if not path.is_empty() and ResourceLoader.exists(path, "Texture2D"):
		return load(path)
	push_warning("Item icon missing: '%s', using fallback" % path)
	if ResourceLoader.exists(FALLBACK_ICON_PATH, "Texture2D"):
		return load(FALLBACK_ICON_PATH)
	return null


func _seed_starter_items() -> void:
	var starters: Variant = DevConfig.get_value("inventory", "starter_items", [])
	if starters is not Array:
		return
	for entry: Variant in starters:
		add_item(str(entry))
