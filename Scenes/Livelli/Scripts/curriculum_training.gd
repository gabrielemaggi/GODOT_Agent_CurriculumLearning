extends Node3D
class_name CurriculumTraining

## List of levels used in curriculum
@export var levels_path: Array[PackedScene]
@export var agent_scene: PackedScene
@export var agent_number: int = Constants.AGENT_NUMBER_TRAIN

var current_level: Node3D
var current_level_idx: int = 0
var level_managers: Array[Node3D] = []
var ticks: int = 0

var agents: Array[Node3D] = []
@export var speed_up: int = 16

var level_start_time: float = 0.0

# Optional logging (commented out)
var logfile

func _ready():
	Engine.physics_ticks_per_second = speed_up * 60
	Engine.time_scale = speed_up * 1.0

	var timestamp = Time.get_date_string_from_system() + "_" + Time.get_time_string_from_system()
	timestamp = timestamp.replace(":", "-")

	var file_path = Constants.LOG_SAVE_PATH + "training_log_" + timestamp + ".dat"
	self.logfile = FileAccess.open(file_path, FileAccess.WRITE)

	init_agents()
	set_current_level()

func _physics_process(delta: float) -> void:
	ticks += 1
	if ticks % 60 == 0:
		check_map_change()

func check_map_change() -> void:
	if current_level_idx >= len(levels_path):
		# All levels done; just run multi-map mode
		return

	var mean_success := 0.0
	for player in agents:
		mean_success += player.ai_controller_3d.success_rate
	mean_success /= max(1, agents.size())

	if mean_success > Constants.MEAN_SUCCESS:
		print("Level complete! Advancing to next level.")
		for player in agents:
			player.ai_controller_3d.reset_success()
		
		next_level()

	elif current_level_idx == len(levels_path) - 1 && ticks > Constants.LAST_LEVEL_TICKS:
		# Special handling for last level timeout
		get_tree().quit()

func set_current_level():
	clear_levels()
	level_start_time = Time.get_ticks_msec() / 1000.0
	if current_level_idx < len(levels_path):
		# Load single level
		current_level = levels_path[current_level_idx].instantiate()
		add_child(current_level)
		agent_level_spawn(current_level, agents)
		level_managers = [current_level]
	elif current_level_idx == len(levels_path):
		print("Last level refresh")
		# Spawn all levels together
		spawn_multi_map()
	else:
		print("No more maps left. Exiting.")
		get_tree().quit()

func clear_levels():
	for level in level_managers:
		if is_instance_valid(level):
			level.queue_free()
	level_managers.clear()

func next_level():
	var time_elapsed = (Time.get_ticks_msec() / 1000.0) - level_start_time
	
	# Optional: Write to file
	if logfile:
		print("Map %d completed in %.2f seconds." % [current_level_idx, time_elapsed])
		logfile.store_line("Map %d completed in %.2f seconds." % [current_level_idx, time_elapsed])
	
	current_level_idx += 1
	set_current_level()


func init_agents():
	for i in range(agent_number):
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
	
	level_managers.clear()

	for i in range(num_maps):
		var current_level = levels_path[i].instantiate()
		add_child(current_level)
		current_level.position.y = current_y
		current_y += y_offset

		var agents_for_this_map = agents_per_map + (1 if i < remainder else 0)
		var map_agents := []

		for j in range(agents_for_this_map):
			if agent_index < agents.size():
				map_agents.append(agents[agent_index])
				agent_index += 1

		agent_level_spawn(current_level, map_agents)
		level_managers.append(current_level)

	if agent_index != agents.size():
		push_warning("Mismatch in agent distribution!")

func agent_level_spawn(level_node: Node3D, agent_group: Array):
	var spawn_point = level_node.find_child("SpawnPoint", true, false)
	var checkpoints_node = level_node.find_child("Checkpoints", true, false)
	var checkpoint_count = checkpoints_node.get_child_count() if checkpoints_node else 0

	for player in agent_group:
		player.spawn_point = spawn_point
		player.n_checkpoints = checkpoint_count
		player.current_world = level_node
		player.respawn_vehicle_at_spawn_point()
