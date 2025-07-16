extends Node3D
class_name AutoTrain

@export var levels: Array[PackedScene]

var batch_size: int = Constants.LEVEL_BATCH_SIZE

var level_managers: Array = []
const position_offset: int = 20
var idx = 0

var player : ControllerRL 


func _ready():
	set_level()
	var veichle = get_node("Level_0/Player")
	player = veichle.ai_controller_3d
	if player:
		connect_player_signal()
	else:
		print("Warning: Player instance not found. Make sure the path is correct.")

	
func connect_player_signal():
	if is_instance_valid(player) and player.next_episode.is_connected(Callable(self, "increment_level")):
		player.next_episode.disconnect(Callable(self, "increment_level"))
	var first_level_instance = level_managers[0]
	player = first_level_instance.get_node("Player").ai_controller_3d
	if player:
		player.next_episode.connect(Callable(self, "increment_level"))
		print("AutoTrain: Connected to player signal for new level batch.")
	else:
		print("AutoTrain: Warning: Player instance not found in the new level. Make sure the path is correct.")


func set_level():
	if idx < len(levels) - 1:
		clear_levels()
		var level = levels[idx]
		spawn_level_managers(level)
		if player: 
			connect_player_signal()

func spawn_level_managers(level) -> void:
	for i in range(batch_size):
		var new_level = level.instantiate()
		new_level.position.y = i * position_offset
		new_level.name = "Level_%d" % i
		add_child(new_level)
		level_managers.append(new_level)
	
func increment_level():
	# print("Recived")
	idx += 1
	# print(idx)
	set_level()

func clear_levels():
	for level_instance in level_managers:
		if is_instance_valid(level_instance):
			level_instance.queue_free()
	level_managers.clear()
