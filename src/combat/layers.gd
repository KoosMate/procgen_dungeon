class_name Layers
extends RefCounted
## Keep these bit values in sync with the project settings.

const UNSET: int = 1 << 0
const PLAYER: int = 1 << 1
const GROUND: int = 1 << 2
const WALL: int = 1 << 3
const PROPS: int = 1 << 4
const INTERACTABLE: int = 1 << 5
const NPC: int = 1 << 6
const ENEMY: int = 1 << 7
const PLAYER_HURTBOX: int = 1 << 8
const ENEMY_HURTBOX: int = 1 << 9

## Body layers only. Hurtboxes are areas.
const BODIES: int = UNSET | PLAYER | GROUND | WALL | PROPS | INTERACTABLE | NPC | ENEMY

## Scenery that blocks sight and projectiles.
const SOLID_WORLD: int = GROUND | WALL | PROPS
