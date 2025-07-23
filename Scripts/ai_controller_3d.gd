extends AIController3D
class_name ControllerRL


var move_action := 0.0
var accel_action := 0.0

var input_smooth_speed := 8.0


var step_wout_preward : int = 0

signal next_episode

var last_step = 0
var level_idx = 0

var success_rate = 0

# ---- STATO DELL'AGENTE ---- #
var reward_position 
var checkpoint_position # non utilizzati da implementare disattivazione
var player_position 
# --------------------------- #

const INPUT_ACCEL := 25.0   # How fast input ramps up
const INPUT_DECAY := 50.0   # How fast input returns to 0
var delta := 0.0

# _player corrisponde alla muscle_car che sta guidando
func reset():
	n_steps = 0
	reward = 0.0
	needs_reset = false
	step_wout_preward = 0
	_player.reset()

func reset_w_done():
	# Da fare se non si ha più la prospettiva di reward successiva
	done = true
	reset()
	
func check_reset_condition():
	n_steps += 1
		
	if n_steps > Constants.MAX_STEPS_AGENT:
		reward += Constants.MAX_STEPS_REW
		# print("Reset")
		reset_w_done()
		
	if step_wout_preward >= Constants.STEP_WITHOUT_REWARD:
		# print("Reset")
		reset()
	
func change_map():
	# print("Emitted")
	level_idx += 1
	next_episode.emit()

func set_max_step(M):
	reset_after = M

func _physics_process(delta: float) -> void:
	if control_mode == ControlModes.HUMAN:
		set_action()

# ------ Funzioni per cambio mappa -----#
func has_suceed():
	success_rate += 1
	
func has_failed():
	success_rate -= 1
	success_rate = max(success_rate, 0)
	
func reset_success():
	success_rate = 0
	
#-- Methods that need implementing using the "extend script" option in Godot --#
func get_obs() -> Dictionary:
	# print(_player)
	var oss = [] 
	var ray_sens = _player.get_observation(); # Cosa vede il veicolo
	var map_sens = _player.maps_observations();
	
	reward_position = map_sens["pos_traguardo"]
	# oss.append(player_position)
	
	# Posizione player e reward
	# oss.append_array([_player.global_position.x, _player.global_position.z])
	# oss.append_array([reward_position.x, reward_position.z])
	
	
	# orientamento reward
	# var goal_vector = (reward_position - _player.global_position).normalized()
	# goal_vector = goal_vector.rotated(Vector3.UP, -rotation.y)
	# oss.append_array([goal_vector.x, goal_vector.y, goal_vector.z])
	
	# Stato agente e azione precedente
	# oss.append(_player.veh_speed) # Velocità del veicolo
	oss.append(clamp(_player.brake / 40.0, -1.0, 1.0))
	oss.append(clamp(_player.engine_force / 40.0, -1.0, 1.0))
	oss.append(clamp(_player.steering, -1.0, 1.0))
	oss.append_array(
		[
			clamp(_player.linear_velocity.x / 40.0, -1.0, 1.0),
			clamp(_player.linear_velocity.y / 40.0, -1.0, 1.0),
			clamp(_player.linear_velocity.z / 40.0, -1.0, 1.0)
		]
	)
	
	oss.append_array(ray_sens["Tipo"])
	oss.append_array(ray_sens["Distanze"])
	
	oss.append(int(map_sens.player_progress_percent) / 100)
	
	# print(oss)
	#print(_player.veh_speed)
	return {"obs": oss}

func get_reward() -> float:	
	if reward < 0:
		step_wout_preward += 1
	else:
		# TODO: Controlla se step_wout_reward = 0
		step_wout_preward = 0
		# step_wout_preward -= 1
		# step_wout_preward = max(0, step_wout_preward)
	return reward
	
func get_action_space() -> Dictionary:
	return {
			"move_action" : {
				"size": 1,
				"action_type": "continuous"
			},
			"accel_action" : {
				"size": 1,
				"action_type": "continuous"
			},
		}
		
func get_action():
	var actions_log = []
	
	
	actions_log.append(_player.movement)
	actions_log.append(_player.acceleration)
	print(actions_log)
	
	return actions_log
	
func set_action(action = null) -> void:	
	if not action:
		if self.delta > 0.0:
			simulate_analog_input(self.delta)
		
		# move_action = Input.get_axis("Right", "Left")
		# accel_action = Input.get_axis("Brake", "Acceleration")
	else:
		move_action = clamp(action["move_action"][0], -1.0, 1.0)
		accel_action = clamp(action["accel_action"][0], -1.0, 1.0)

func simulate_analog_input(delta: float) -> void:
	var right = Input.get_action_strength("Right") 
	var left = Input.get_action_strength("Left")
	var accell = Input.get_action_strength("Acceleration") 
	var brk = Input.get_action_strength("Brake")


	# --- Simulate analog for horizontal movement (Right / Left) --- #
	if right:
		move_action -= INPUT_ACCEL * delta
	elif left:
		move_action += INPUT_ACCEL * delta
	else:
		move_action = lerp(move_action, 0.0, INPUT_DECAY * delta)
	move_action = clamp(move_action, -1.0, 1.0)

	# --- Simulate analog for acceleration (Acceleration / Brake) --- #
	if accell:
		accel_action += INPUT_ACCEL * delta
	elif brk:
		accel_action -= INPUT_ACCEL * delta
	else:
		accel_action = lerp(accel_action, 0.0, INPUT_DECAY * delta)
	accel_action = clamp(accel_action, -1.0, 1.0)



func get_info() -> Dictionary:
	if done: 
		return {"level_index": level_idx}
	return {}
	
# -----------------------------------------------------------------------------#
#-- Methods that can be overridden if needed --#

#func get_obs_space() -> Dictionary:
# May need overriding if the obs space is complex
#	var obs = get_obs()
#	return {
#		"obs": {
#			"size": [len(obs["obs"])],
#			"space": "box"
#		},
#	}
