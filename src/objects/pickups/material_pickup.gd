class_name MaterialPickup
extends GroundPickup

const SCENE_PATH: String = "res://src/objects/pickups/material_pickup.tscn"
const COLORS: Dictionary[String, Color] = {
	"wood": Color(0.55, 0.32, 0.14),
	"copper_bar": Color(0.8, 0.45, 0.19),
	"silver_bar": Color(0.72, 0.8, 0.88),
	"golden_bar": Color(0.95, 0.75, 0.22),
}
static var _scene: PackedScene

@export_enum("wood", "copper_bar", "silver_bar", "golden_bar") var material_id: String = "wood"
@export_range(1, 999) var amount: int = 1


static func prepare_resources() -> void:
	if _scene == null:
		_scene = load(SCENE_PATH) as PackedScene


static func spill(
		anchor: Node3D, id: String, quantity: int, direction: Vector3,
		landing_offset: Vector3 = Vector3.ZERO
) -> void:
	if quantity <= 0 or not Crafting.MATERIAL_IDS.has(id) or anchor.get_parent() == null:
		return
	prepare_resources()
	var pickup: MaterialPickup = _scene.instantiate() as MaterialPickup
	pickup.material_id = id
	pickup.amount = quantity
	var heading: Vector3 = Vector3(direction.x, 0, direction.z).normalized()
	pickup._toss_from(anchor, heading, landing_offset)


func _ready() -> void:
	_build_visual()
	super._ready()


func _build_visual() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = COLORS.get(material_id, Color.WHITE)
	material.metallic = 0.0 if material_id == "wood" else 0.65
	material.roughness = 0.75 if material_id == "wood" else 0.35
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 0.25
	_visual.scale = Vector3.ONE * 1.35
	if material_id == "wood":
		var log_mesh: CylinderMesh = CylinderMesh.new()
		log_mesh.top_radius = 0.055
		log_mesh.bottom_radius = 0.055
		log_mesh.height = 0.3
		log_mesh.radial_segments = 6
		for index: int in range(3):
			var log_instance: MeshInstance3D = MeshInstance3D.new()
			log_instance.mesh = log_mesh
			log_instance.material_override = material
			log_instance.rotation.z = PI / 2.0
			log_instance.position = Vector3(0, 0.05 if index == 2 else 0.0, (index - 1) * 0.08)
			_visual.add_child(log_instance)
	else:
		var bar: BoxMesh = BoxMesh.new()
		bar.size = Vector3(0.28, 0.1, 0.16)
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = bar
		mesh.material_override = material
		_visual.add_child(mesh)
	var label: Label3D = $NameLabel
	label.text = Crafting.MATERIAL_NAMES.get(material_id, material_id)
	label.modulate = material.albedo_color.lightened(0.3)


func _collect(_body: Node3D) -> void:
	var before: int = Crafting.get_material(material_id)
	var gained: int = mini(amount, Crafting.MAX_MATERIAL_AMOUNT - before)
	if gained <= 0 or not Crafting.MATERIAL_IDS.has(material_id):
		return
	# Guard against collection during the wallet signal.
	_collected = true
	Crafting.add_material(material_id, gained)
	amount -= gained
	DamageNumber.spawn_accumulated(self, gained,
			" " + Crafting.MATERIAL_NAMES[material_id], COLORS[material_id], TEXT_HEIGHT)
	if amount <= 0:
		queue_free()
	else:
		_collected = false
