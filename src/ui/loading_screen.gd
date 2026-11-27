class_name LoadingScreen
extends Control
## Shows scene loading progress.

@onready var message_label: Label = %MessageLabel
@onready var progress_bar: ProgressBar = %ProgressBar


func set_message(text: String) -> void:
	message_label.text = text


func set_progress(ratio: float) -> void:
	progress_bar.value = ratio
