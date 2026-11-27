extends GridMap

## Filter vegetation collision at runtime because the mesh library is binary.
const NON_SOLID_NAME_PREFIXES: PackedStringArray = ["grass", "flower_", "mushroom_"]


func _enter_tree() -> void:
	if mesh_library == null:
		return

	var filtered_library := mesh_library.duplicate() as MeshLibrary
	if filtered_library == null:
		return

	for item_id: int in filtered_library.get_item_list():
		if _is_non_solid_name(filtered_library.get_item_name(item_id)):
			var no_shapes: Array[Shape3D] = []
			filtered_library.set_item_shapes(item_id, no_shapes)

	mesh_library = filtered_library


func _is_non_solid_name(item_name: String) -> bool:
	var normalized_name := item_name.to_lower()
	for name_prefix: String in NON_SOLID_NAME_PREFIXES:
		if normalized_name.begins_with(name_prefix):
			return true
	return false
