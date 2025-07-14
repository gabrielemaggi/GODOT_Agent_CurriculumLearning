extends Node3D
class_name AutoTrain

@export var levels: Array[PackedScene]

var batch_size: int = Constants.LEVEL_BATCH_SIZE

var level_managers: Array = []
const position_offset: int = 20
var idx = 0

var player : AVC 

func _ready():
	set_level()
	player = get_node("Level_0/Player")
	
	if player:
		connect_player_signal()
	else:
		print("Warning: Player instance not found. Make sure the path is correct.")

func connect_player_signal():
	player.next_episode.connect(Callable(self, "increment_level"))
	print("Connected to player signal.")

func set_level():
	if idx < len(levels):
		clear_levels()
		var level = levels[idx]
		spawn_level_managers(level)

func spawn_level_managers(level) -> void:
	for i in range(batch_size):
		var new_level = level.instantiate()
		new_level.position.y = i * position_offset
		new_level.name = "Level_%d" % i
		add_child(new_level)
		level_managers.append(new_level)

func increment_level():
	idx += 1
	set_level()

func clear_levels():
	for level_instance in level_managers:
		if is_instance_valid(level_instance):
			level_instance.queue_free()
	level_managers.clear()
