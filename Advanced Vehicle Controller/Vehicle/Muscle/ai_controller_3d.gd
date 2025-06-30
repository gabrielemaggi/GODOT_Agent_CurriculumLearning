extends AIController3D

var move_action : float = 0.0
var accel_action : float = 0.0

#-- Methods that need implementing using the "extend script" option in Godot --#
func get_obs() -> Dictionary:
	return {"obs":[]}

func get_reward() -> float:	
	return 0.0
	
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
