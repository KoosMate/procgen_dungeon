@tool
extends Node3D

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/PlayerCamera

@export_group("Framing")
## Set the initial distance directly in the editor and on load.
@export_range(2.0, 30.0, 0.1, "suffix:m") var camera_distance: float = 10.0:
	set(value):
		camera_distance = value
		if Engine.is_editor_hint() or not is_node_ready():
			_current_distance = value
		_update_framing()
@export_range(10.0, 89.0, 0.1, "degrees") var camera_pitch: float = 50.0:
	set(value):
		camera_pitch = value
		_update_framing()
@export_range(20.0, 100.0, 0.1, "degrees") var camera_fov: float = 50.0:
	set(value):
		camera_fov = value
		_update_framing()
@export_range(0.0, 2.0, 0.05, "suffix:m") var aim_height: float = 0.4:
	set(value):
		aim_height = value
		_update_framing()

@export_group("Rotation")
@export var rotation_speed: float = 3.5
@export var rotation_response: float = 10.0

@export_group("Zoom")
@export_range(0.1, 5.0, 0.1, "suffix:m") var zoom_step: float = 1.0
@export var zoom_response: float = 8.0
@export_range(2.0, 30.0, 0.1, "suffix:m") var zoom_min: float = 4.0
@export_range(2.0, 30.0, 0.1, "suffix:m") var zoom_max: float = 18.0

var _rotation_velocity: float = 0.0
var _current_distance: float = 10.0

func _ready() -> void:
	_current_distance = camera_distance
	_update_framing()

# Let scrolling menus consume the wheel first.
func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = clampf(camera_distance - zoom_step, zoom_min, zoom_max)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = clampf(camera_distance + zoom_step, zoom_min, zoom_max)

# Follow the player on the same physics clock.
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var input_axis: float = Input.get_axis("camera_switch_right", "camera_switch_left")
	var target_velocity: float = input_axis * rotation_speed
	_rotation_velocity = lerpf(_rotation_velocity, target_velocity, minf(rotation_response * delta, 1.0))
	camera_pivot.rotation.y += _rotation_velocity * delta

	if not is_equal_approx(_current_distance, camera_distance):
		_current_distance = lerpf(_current_distance, camera_distance, minf(zoom_response * delta, 1.0))
		_update_framing()

func _update_framing() -> void:
	if camera == null:
		return
	var pitch: float = deg_to_rad(camera_pitch)
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	camera.position = Vector3(0.0, aim_height + _current_distance * sin(pitch), _current_distance * cos(pitch))
	camera.fov = camera_fov
