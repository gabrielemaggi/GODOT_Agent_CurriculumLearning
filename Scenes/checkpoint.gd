extends Area3D

var id = ""

func _ready():
	set_id(get_parent().name)
	
func set_id(val):
	id = val

func _on_body_entered(body: AVC) -> void:
	body.passed_checkpoint(id)
