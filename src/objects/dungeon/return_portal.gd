class_name ReturnPortal
extends Area3D

signal return_requested

const LABEL_SCENE: PackedScene = preload("res://src/ui/portal_label.tscn")

var player: CharacterBody3D
var must_leave_first: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.8
	shape.height = 1.5
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.75
	add_child(collider)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 0.755
	mesh.outer_radius = 0.805
	ring.mesh = mesh
	ring.position.y = 0.08
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = GlassStyles.GOLDEN_FONT_COLOR
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 0.5
	ring.material_override = material
	add_child(ring)
	var label_viewport: SubViewport = LABEL_SCENE.instantiate() as SubViewport
	add_child(label_viewport)
	var label: Sprite3D = Sprite3D.new()
	label.texture = label_viewport.get_texture()
	label.position.y = 0.85
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	add_child(label)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body == player and not must_leave_first and Globals.player_health > 0:
		return_requested.emit()


func _on_body_exited(body: Node3D) -> void:
	if body == player:
		must_leave_first = false
