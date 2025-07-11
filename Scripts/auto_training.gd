@tool
extends Node3D

# Exposed variables in the editor
@export var scene: PackedScene
@export var grid_size: Vector3i = Vector3i(1, 1, 1)

func _ready():
	if not scene:
		print("No scene assigned. Please set a valid PackedScene.")
		return

	# Step 1: Instantiate a temporary scene to calculate its size
	var temp_instance = scene.instantiate()
	add_child(temp_instance)
	var aabb = temp_instance.get_aabb()
	remove_child(temp_instance)
	temp_instance.queue_free()

	var size = aabb.size

	if size.x <= 0 or size.y <= 0 or size.z <= 0:
		print("Scene has an invalid bounding box size. Make sure it contains visible geometry.")
		return

	# Step 2: Create and position each instance in a 3D grid
	for x in range(grid_size.x):
		for y in range(grid_size.y):
			for z in range(grid_size.z):
				var instance = scene.instantiate()
				var position = Vector3(
					x * size.x,
					y * size.y,
					z * size.z
				)
				instance.position = position
				add_child(instance)
