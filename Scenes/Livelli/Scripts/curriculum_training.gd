extends Node3D
class_name curriculum_training

## List of levels used in curriculum
@export var levels_path: Array[PackedScene]
@export var agent_scene: PackedScene

var current_level
var current_level_idx: int = 0
var level_managers: Array = []
var ticks = 0

var agents = []
@export var speed_up = 16

## Called when the node enters the scene tree for the first time
func _ready():
	Engine.physics_ticks_per_second = speed_up * 60
	Engine.time_scale = speed_up * 1.0
	
	spawn_agents()
	
	var game_inst = set_current_level()

	for player in agents:
		player.current_world = game_inst
		player.respawn_vehicle_at_spawn_point()
		
	# agents[0].ai_controller_3d.next_episode.connect(next_level)

func _physics_process(delta: float) -> void:
	ticks += 1
	if ticks % 60 == 0:
		check_map_change()

func check_map_change() -> void:
	var mean_success = 0
	for player in agents:
		mean_success += player.ai_controller_3d.success_rate
	mean_success = mean_success / len(agents)
	print(mean_success)
	if (mean_success > Constants.MEAN_SUCCESS):
		print("next level wooop")
		mean_success = 0
		for player in agents:
			player.ai_controller_3d.reset_success()
		next_level()
	
func set_current_level():
	clear_levels()
	if current_level_idx < len(levels_path):
		current_level = levels_path[current_level_idx].instantiate()
		# current_level.agents = agents
		add_child(current_level)
		for player in agents:
			player.spawn_point = current_level.find_child("SpawnPoint", true, false)
			var chs = current_level.find_child("Checkpoints", true, false)
			player.n_checkpoints = chs.get_child_count()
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
	# Incremento indice della mappa
	current_level_idx += 1
	# Istanzio la mappa
	var game_instance = set_current_level()
	# Inizializzo gli agenti
	for player in agents:
		player.current_world = game_instance
		player.respawn_vehicle_at_spawn_point()

func spawn_agents():
	for i in range(Constants.AGENT_NUMBER_TRAIN):
		var agent = agent_scene.instantiate()
		add_child(agent)
		agent.respawn_vehicle_at_spawn_point()
		agents.append(agent)
