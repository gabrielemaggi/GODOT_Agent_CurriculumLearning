extends Area3D

func _on_body_entered(body) -> void:
	if is_instance_of(body, AVC):
		body.passed_goal()
	
	
