extends Node
class_name StateMachine

var states: Dictionary[String, State] = {}
var active_state: State
@export var initial_state: State


func _ready() -> void:
	for state: Node in get_children():
		if state is State:
			states[state.name.to_lower()] = state
			state.transitioned.connect(_on_state_transitioned)

	if initial_state:
		initial_state.enter()
		active_state = initial_state


func _process(delta: float) -> void:
	if active_state != null:
		active_state.process(delta)


func _physics_process(delta: float) -> void:
	if active_state != null:
		active_state.physics_process(delta)


func _on_state_transitioned(state: State, new_state_name: String) -> void:
	if active_state != state or state == null:
		return
	_change_state(new_state_name)


## Forcing the Hurt state again restarts the stagger.
func force_transition(new_state_name: String) -> void:
	_change_state(new_state_name)


func _change_state(new_state_name: String) -> void:
	var new_state: State = states.get(new_state_name.to_lower())
	if not new_state:
		push_warning("%s: no state named '%s'" % [get_parent().name, new_state_name])
		return

	if active_state:
		active_state.exit()

	new_state.enter()
	active_state = new_state
