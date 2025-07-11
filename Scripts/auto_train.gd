extends Node3D
class_name LevelBatch

@export var level: PackedScene
var batch_size: int = 5

var level_managers: Array = []
const position_offset: int = 20

func _ready():
	spawn_level_managers()

func spawn_level_managers() -> void:
	for i in range(batch_size):
		var new_level = level.instantiate()
		new_level.position.y = i * position_offset
		new_level.name = "Level_%d" % i
		add_child(new_level)
		level_managers.append(new_level)
