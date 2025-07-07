extends Area3D


func _on_body_entered(body: AVC) -> void:
	body.passed_goal()
