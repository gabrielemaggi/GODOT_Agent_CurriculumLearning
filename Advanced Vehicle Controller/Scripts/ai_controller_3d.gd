extends AIController3D
class_name ControllerRL

var move_action : float = 0.0
var accel_action : float = 0.0

@onready var muscle_car: AVC = $".."

func reset():
	done = true
	n_steps = 0
	reward = 0.0
	needs_reset = false
	muscle_car.reset()

func check_reset_condition():
	n_steps += 1
	if n_steps > reset_after:
		print("Reset")
		reset()
		
func set_max_step(max):
	reset_after = max
	
#-- Methods that need implementing using the "extend script" option in Godot --#
func get_obs() -> Dictionary:
	var oss = [] 
	var ray_sens = muscle_car.get_observation(); # Cosa vede il veicolo
	
	oss.append_array(ray_sens["Tipo"])
	oss.append_array(ray_sens["Distanze"])
	oss.append(muscle_car.veh_speed) # Velocità del veicolo
	
	# print(oss)
	#print(muscle_car.veh_speed)
	return {"obs": oss}

func get_reward() -> float:	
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
