class_name Item
extends Resource

## NONE is reserved for items that cannot be equipped.
enum SlotType { SWORD, HELMET, CHEST, LEGS, FEET, RING, NECKLACE, NONE }
enum Tier { WOODEN, COPPER, SILVER, GOLDEN }

@export var id: String = ""
@export var name: String = ""
@export var icon: Texture2D
@export var tier: Tier = Tier.WOODEN
@export var equip_slot: SlotType = SlotType.SWORD
## An empty cost means the item cannot be crafted.
@export var cost: Dictionary[String, int] = {}

const BETTER_STAT_COLOR: Color = Color(0.49, 0.72, 0.42)
const WORSE_STAT_COLOR: Color = Color(0.82, 0.38, 0.32)


func tooltip(compared_to: Item = null) -> String:
	var tier_name: String = "(%s)" % Tier.keys()[tier].capitalize()
	var text: String = RichTooltip.title(name, tier_name)
	var stats: String = _stats_text(compared_to)
	if not stats.is_empty():
		text += "\n\n"
		if compared_to != null:
			text += "[color=#%s]Equipped: %s[/color]\n" % [
					RichTooltip.SUBDUED_COLOR.to_html(false), compared_to.name]
		text += stats
	return text


func _stats_text(_compared_to: Item = null) -> String:
	return ""


func _comparison_suffix(delta: float, decimals: int = 0) -> String:
	if is_zero_approx(delta):
		return ""
	var color: Color = BETTER_STAT_COLOR if delta > 0.0 else WORSE_STAT_COLOR
	var value: String = "%.1f" % delta if decimals > 0 else str(int(delta))
	var sign_text: String = "+" if delta > 0.0 else ""
	return " [color=#%s](%s%s)[/color]" % [color.to_html(false), sign_text, value]
