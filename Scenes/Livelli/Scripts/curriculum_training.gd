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


var logfile

func _ready():
	Engine.physics_ticks_per_second = speed_up * 60
	Engine.time_scale = speed_up * 1.0
	
	#var file_path = "res://logs/run_logs/log_game.dat"
	#self.logfile = FileAccess.open(file_path, FileAccess.WRITE_READ)
		
	#if not FileAccess.file_exists(file_path):
	#else:
	#	self.logfile = FileAccess.open(file_path, FileAccess.READ_WRITE)
	
	init_agents()
	set_current_level()
	
func _physics_process(delta: float) -> void:
	ticks += 1
	if ticks % 60 == 0:
		check_map_change()
	
func check_map_change() -> void:
	var mean_success = 0
	for player in agents:
		mean_success += player.ai_controller_3d.success_rate
	mean_success = mean_success / len(agents)
	# print(mean_success)
	if not current_level_idx == len(levels_path): # Rimuovi se non serve
		if (mean_success > Constants.MEAN_SUCCESS):
			# print("next level wooop")
			mean_success = 0
			for player in agents:
				player.ai_controller_3d.reset_success()
			var logstring = "Map Changed to: " + str(self.current_level_idx + 1) + " in " + str(self.ticks) + "\n"
			next_level()
			# save_to_file(logstring)
			
	else: # Rimuovi se non serve
		if ticks > Constants.LAST_LEVEL_TICKS:
			get_tree().quit()


#func save_to_file(content):
#	self.logfile.store_string(content)
	
func set_current_level():
	clear_levels()
	if current_level_idx < len(levels_path):
		current_level = levels_path[current_level_idx].instantiate()
		
		add_child(current_level)
		agent_level_spawn(current_level, agents)
		
		level_managers.append(current_level)
		
		return current_level
		
	elif current_level_idx == len(levels_path):
		spawn_multi_map()
		return
		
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


func init_agents():
	for i in range(Constants.AGENT_NUMBER_TRAIN):
		var agent = agent_scene.instantiate()
		add_child(agent)
		agent.respawn_vehicle_at_spawn_point()
		agents.append(agent)



func spawn_multi_map():
	clear_levels()
	var y_offset := Constants.LEVEL_Y_BATCH_POSITION 
	var current_y := 0
	var num_maps := len(levels_path)
	if num_maps == 0:
		return 
	var total_agents := agents.size()
	if total_agents == 0:
		return  
	var agents_per_map = floor(total_agents / num_maps) 
	var remainder := total_agents % num_maps  
	var agent_index := 0
	level_managers = []  
	for i in range(num_maps):
		var current_level = levels_path[i].instantiate()
		add_child(current_level)
		current_level.position.y = current_y  
		current_y += y_offset  
		var agents_for_this_map = agents_per_map
		if i < remainder:
			agents_for_this_map += 1 
		var map_agents := []
		for j in range(agents_for_this_map):
			if agent_index < agents.size():
				map_agents.append(agents[agent_index])
				agent_index += 1
		agent_level_spawn(current_level, map_agents)
		level_managers.append(current_level)
	if agent_index != agents.size():
		push_warning("Not all agents were assigned to maps! Mismatch in distribution.")


func agent_level_spawn(cl, agent_group):
	for player in agent_group:
		player.spawn_point = cl.find_child("SpawnPoint", true, false)
		var chs = cl.find_child("Checkpoints", true, false)
		player.n_checkpoints = chs.get_child_count()
		player.current_world = cl
		player.respawn_vehicle_at_spawn_point()
