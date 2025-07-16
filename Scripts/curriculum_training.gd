extends Node3D
class_name curriculum_training
# Thanks to https://github.com/Ruben-2828/RL-Godot-Pedestrian-Simulation/blob/main/docs/user_guide.md

## List of levels used in curriculum
@export var levels_path: Array[PackedScene]
@onready var player: AVC = $Player

var current_level
var current_level_idx: int = 0
var level_managers: Array = []

@export var speed_up = 16

## Called when the node enters the scene tree for the first time
func _ready():
	Engine.physics_ticks_per_second = speed_up * 60
	Engine.time_scale = speed_up * 1.0

	var game_inst = set_current_level()
	player.current_world = game_inst
	player.respawn_vehicle_at_spawn_point()

	# var agent = get_node("Player").ai_controller_3d
	player.ai_controller_3d.next_episode.connect(next_level)
	
## Set current level for every level manager
func set_current_level():

	clear_levels()
	if current_level_idx < len(levels_path):
		current_level = levels_path[current_level_idx].instantiate()
		add_child(current_level)
		current_level_idx += 1
		player.spawn_point = current_level.find_child("SpawnPoint", true, false)
		level_managers.append(current_level)
		
		return current_level
	else:
		get_tree().quit()
		return

func clear_levels():
	for level_instance in level_managers:
		if is_instance_valid(level_instance):
			level_instance.queue_free()
	level_managers.clear()

func next_level():
	var game_instance = set_current_level()
	player.current_world = game_instance
	
