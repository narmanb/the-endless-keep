extends StaticBody3D

signal used(fixture: StaticBody3D)

var id: String
var kind: String
var required_item := ""
var caption: String
var available := true

func interaction_label() -> String:
	return caption if available else ""

func interact() -> void:
	if available:
		used.emit(self)

func consume() -> void:
	available = false
	hide()
	collision_layer = 0

func raise_gate() -> void:
	available = false
	collision_layer = 0
	var animation := create_tween()
	animation.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	animation.tween_property(self, "position:y", position.y + 2.8, 0.36)
	animation.tween_callback(hide)
