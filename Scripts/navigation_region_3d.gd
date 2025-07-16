extends NavigationRegion3D

@export var player: Node3D
@export var goal: Node3D
@export var path_node: Path3D

func _process(delta):
	# Recalculate path (optimize this later to avoid per-frame updates)
	var start = player.global_position
	var end = goal.global_position
	var path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, start, end, false)
	
	# Update the Path3D's curve
	var curve : Curve3D
	var points = []
	for p in path: 
		point = Curve3DPoint.create(p)
		points.append(point)
	curve.points = points
	path_node.curve = curve
	
