extends Node3D

var player : Node3D
var path_node : Path3D

var traguardo : Node3D
var checkpoints : Node3D
var inverse_transform 

func _ready():
	player = get_node("../Player")
	path_node = get_node("Path3D")
	
	traguardo = get_node("Traguardo")
	checkpoints = get_node("Checkpoints")
	
	if player == null:
		push_error("Player node not found!")
	if path_node == null:
		push_error("Path node not found!")
	
	inverse_transform = path_node.transform.affine_inverse()

func __player_percent():
	# Get player's world position
	var player_pos = player.global_position
	# Optional: Get offset (distance along the path)
	
	
	var offset = path_node.curve.get_closest_offset(inverse_transform * player_pos)
	var position = path_node.curve.get_closest_point(inverse_transform * player_pos)
	var path_length = path_node.curve.get_baked_length()
	var progress_percent = offset / path_length

	return progress_percent * 100
	
func map_informations() -> Dictionary:
	var info = {
		"pos_traguardo": inverse_transform * traguardo.global_position,
		"pos_checkpoint": [],
		"pos_player": inverse_transform * player.global_position,
		"player_progress_percent": __player_percent()
	}

	for i in range(0, checkpoints.get_child_count()):
		var checkpoint = checkpoints.get_child(i)
		if checkpoint is Node3D:
			info["pos_checkpoint"].append(inverse_transform * checkpoint.global_position)
	return info
