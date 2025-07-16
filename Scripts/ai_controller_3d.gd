extends AIController3D
class_name ControllerRL

var move_action : float = 0.0
var accel_action : float = 0.0

var step_wout_preward : int = 0

signal next_episode

var last_step = 0
var level_idx := 0

# ---- STATO DELL'AGENTE ---- #
var reward_position 
var checkpoint_position # non utilizzati da implementare disattivazione
var player_position 
# --------------------------- #

	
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
	
#-- Methods that need implementing using the "extend script" option in Godot --#
func get_obs() -> Dictionary:
	# print(_player)
	var oss = [] 
	var ray_sens = _player.get_observation(); # Cosa vede il veicolo
	var map_sens = _player.maps_observations();
	
	reward_position = map_sens["pos_traguardo"]
	# oss.append(player_position)
	oss.append_array([reward_position.x, reward_position.z])
	
	oss.append(map_sens.player_progress_percent / 100.0)	
	oss.append_array(ray_sens["Tipo"])
	oss.append_array(ray_sens["Distanze"])
	# oss.append(_player.veh_speed) # Velocità del veicolo
	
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
	
func set_action(action) -> void:	
	move_action = clamp(action["move_action"][0], -1.0, 1.0)
	accel_action = clamp(action["accel_action"][0], -1.0, 1.0)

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
