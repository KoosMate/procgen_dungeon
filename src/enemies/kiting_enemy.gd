class_name KitingEnemy
extends BaseEnemy

@export_group("Kiting")
## Retreat distance at scale 1.
@export_range(0.5, 10.0, 0.1, "or_greater") var keep_away_distance: float = 3.0
