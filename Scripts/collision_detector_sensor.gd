extends Area3D

func _on_body_entered(body: Node3D) -> void:
	var veich = get_parent()
	if body != veich:
	#	print("boink")
		veich.hit_obstacle()
		veich.reset()
	# body.hit_obstacle()
