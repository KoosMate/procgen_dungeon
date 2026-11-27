# Procedurally Generated Dungeon Crawler

A Godot game built for a Computer Science BSc thesis at the University of Szeged.

## Run or build

1. Install Git LFS and run `git lfs pull` in the project root.
2. Open `project.godot` in Godot 4.7 and press **F5** to play.
3. To build, install the matching export templates and add a preset under **Project → Export**. Include `CREDITS.md` and `data/*.json` in the non-resource filter, then click **Export Project**.

## Directory structure

- `src/` — Scenes and scripts for gameplay, levels, and UI
  - `combat/` — Attacks, hit detection, and damage effects
  - `enemies/` — Enemy scenes and AI states
  - `interactables/` — Interactions with chests, NPCs, and dungeon entrances
  - `items/` — Classes for weapons, armor, and accessories
  - `levels/` — Hub world, dungeon generation, and run progression
  - `npcs/` — Blacksmith and town wizard scenes
  - `objects/` — Scenery, lights, chests, portals, and pickups
  - `player/` — Player controls, camera, dodging, and targeting
  - `skills/` — Passive skill properties and bonuses
  - `ui/` — Menus, HUDs, prompts, and tooltips
- `autoload/` — Global systems for inventory, crafting, saves, and scene transitions
- `data/` — Item and skill definitions in JSON
- `dialogue/` — NPC conversations and the dialogue balloon
- `graphics/` — 3D models, fonts, themes, and UI assets
- `addons/` — Dialogue Manager plugin
- `tests/` — Checks for dungeon generation and progression
