class_name CombatBalance
extends RefCounted

const ARMOR_HALF_DAMAGE: float = 30.0
const MAX_DAMAGE_REDUCTION: float = 0.7
const POTION_HEAL: int = 35
const POTION_COOLDOWN: float = 1.25
const STARTING_POTIONS: int = 4


static func damage_after_armor(damage: int, armor: int, armor_pierce: int = 0) -> int:
	return maxi(1, roundi(maxi(1, damage) * (1.0 - armor_reduction(armor, armor_pierce))))


static func armor_reduction(armor: int, armor_pierce: int = 0) -> float:
	var effective_armor: float = float(maxi(0, armor - maxi(0, armor_pierce)))
	return minf(MAX_DAMAGE_REDUCTION,
			effective_armor / (effective_armor + ARMOR_HALF_DAMAGE))
