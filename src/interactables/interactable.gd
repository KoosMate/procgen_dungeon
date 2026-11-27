extends Area3D
class_name Interactable
## Show an interaction prompt while the player is in range.


@export var interaction_name: String = "interaction_name"
@export var interaction_text: String = "interaction_text"
@export var interaction_btn_texture: Texture2D
@export var interaction_prompt_scene: PackedScene = preload("res://src/ui/interaction_button.tscn")
## Offset for world-space prompts only.
@export var interaction_prompt_offset: Vector3 = Vector3.ZERO

const HIGHLIGHT_COLOR: Color = Color(1.0, 0.72, 0.3, 0.32)

var interaction_prompt: Node
var player_near: bool = false
var interaction_enabled: bool = true
var _highlight_material: StandardMaterial3D
var _highlighted_meshes: Array[MeshInstance3D] = []
var _previous_overlays: Dictionary[MeshInstance3D, Material] = {}


func _ready() -> void:
	interaction_prompt = interaction_prompt_scene.instantiate()
	if interaction_prompt is Node3D:
		(interaction_prompt as Node3D).position = interaction_prompt_offset
	add_child(interaction_prompt)
	_highlight_material = StandardMaterial3D.new()
	_highlight_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_material.albedo_color = HIGHLIGHT_COLOR
	_collect_highlight_meshes()
	interaction_prompt.set("name_label", interaction_name)
	interaction_prompt.set("text_label", interaction_text)
	interaction_prompt.set("prompt_texture", interaction_btn_texture)
	interaction_prompt.call("refresh_labels")
	Globals.pause_menu_active_changed.connect(_on_pause_menu_active_changed)


## Consume the press so only one nearby object responds.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or not interaction_enabled or not player_near:
		return
	get_viewport().set_input_as_handled()
	interact()


func interact() -> void:
	push_warning("%s: interact() not implemented" % name)


func disable_interaction() -> void:
	interaction_enabled = false
	interaction_prompt.call("disappear")
	_set_highlighted(false)


func _on_pause_menu_active_changed(is_active: bool) -> void:
	if is_active:
		interaction_prompt.call("hide_instantly")
		_set_highlighted(false)
	elif player_near and interaction_enabled:
		# Let the next window take the pause lock before showing the prompt again.
		_reappear.call_deferred()


func _reappear() -> void:
	if Globals.pause_menu_active or not player_near or not interaction_enabled:
		return
	interaction_prompt.call("appear")
	_set_highlighted(true)


func _on_area_entered(_area: Area3D) -> void:
	player_near = true
	_reappear()


func _on_area_exited(_area: Area3D) -> void:
	interaction_prompt.call("disappear")
	_set_highlighted(false)
	player_near = false


## Include the visual siblings of this interaction area.
func _collect_highlight_meshes() -> void:
	var visual_owner: Node = get_parent()
	if visual_owner == null:
		return
	var candidates: Array[Node] = visual_owner.find_children("*", "MeshInstance3D", true, false)
	for candidate: Node in candidates:
		if candidate is MeshInstance3D:
			_highlighted_meshes.append(candidate as MeshInstance3D)


func _set_highlighted(enabled: bool) -> void:
	if enabled:
		for mesh: MeshInstance3D in _highlighted_meshes:
			if not is_instance_valid(mesh):
				continue
			if not _previous_overlays.has(mesh):
				_previous_overlays[mesh] = mesh.material_overlay
			mesh.material_overlay = _highlight_material
		return

	for mesh: MeshInstance3D in _highlighted_meshes:
		if not is_instance_valid(mesh) or mesh.material_overlay != _highlight_material:
			continue
		var previous_overlay: Material = _previous_overlays.get(mesh) as Material
		mesh.material_overlay = previous_overlay
	_previous_overlays.clear()
