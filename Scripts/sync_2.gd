extends "res://addons/godot_rl_agents/sync.gd"

@export var record_during_training_inference: bool = false
@export var training_inference_record_agent_index: int = 0

var _awaiting_action_for_recording: bool = false
var _last_sent_obs_for_recording = null

func _ready():
	await super._ready()

func _training_process():
	if connected:
		get_tree().set_pause(true)
		if just_reset:
			just_reset = false
			var obs = _get_obs_from_agents(agents_training)
			var reply = {"type": "reset", "obs": obs}
			_send_dict_as_json_message(reply)

			if record_during_training_inference:
				_record_observation_sent(obs)
				_awaiting_action_for_recording = false
				_last_sent_obs_for_recording = null

			get_tree().set_pause(false)
			return
		if need_to_send_obs:
			need_to_send_obs = false
			var reward = _get_reward_from_agents()
			var done_flags_before_get = []
			for agent in agents_training:
				done_flags_before_get.append(agent.get_done())

			var done = _get_done_from_agents()

			if record_during_training_inference:
				var recording_agent_idx = training_inference_record_agent_index
				if recording_agent_idx == -1:
					recording_agent_idx = 0
				if recording_agent_idx < done_flags_before_get.size():
					var agent_was_done_before_reset: bool = done_flags_before_get[recording_agent_idx]

					if agent_was_done_before_reset:
						demo_trajectories.append(current_demo_trajectory.duplicate(true))
						print("[Sync Extension][Training Inference Recorder] Recorded episode (done) count: %d" % demo_trajectories.size())
						current_demo_trajectory[0].clear()
						current_demo_trajectory[1].clear()
						_awaiting_action_for_recording = false
						_last_sent_obs_for_recording = null

			var obs = _get_obs_from_agents(agents_training)
			var reply = {"type": "step", "obs": obs, "reward": reward, "done": done}
			_send_dict_as_json_message(reply)

			if record_during_training_inference:
				_record_observation_sent(obs)

		var handled = super.handle_message()

func _set_agent_actions(actions, agents: Array = all_agents):
	super._set_agent_actions(actions, agents)

	if record_during_training_inference and _awaiting_action_for_recording and agents == agents_training:
		_record_action_received_internal(actions)
		_awaiting_action_for_recording = false
		_last_sent_obs_for_recording = null

func _record_observation_sent(observations_array: Array):
	var recording_agent_idx = training_inference_record_agent_index
	if recording_agent_idx == -1:
		recording_agent_idx = 0
	if recording_agent_idx >= observations_array.size():
		push_warning("Training Inference Recorder: Observation index %d out of bounds (obs array size %d)" % [recording_agent_idx, observations_array.size()])
		return

	var obs_dict: Dictionary = observations_array[recording_agent_idx]
	if not obs_dict.has("obs"):
		push_error("Training Inference Recorder: Observation dict missing 'obs' key.")
		return

	_last_sent_obs_for_recording = obs_dict["obs"]
	_awaiting_action_for_recording = true

func _record_action_received_internal(actions_array: Array):
	var recording_agent_idx = training_inference_record_agent_index
	if recording_agent_idx == -1:
		recording_agent_idx = 0
	if recording_agent_idx >= actions_array.size():
		push_warning("Training Inference Recorder: Action index %d out of bounds (action array size %d)" % [recording_agent_idx, actions_array.size()])
		return

	if _last_sent_obs_for_recording == null:
		push_warning("Training Inference Recorder: Trying to record action but no observation was stored.")
		return

	var action_dict = actions_array[recording_agent_idx]
	current_demo_trajectory[0].append(_last_sent_obs_for_recording)
	current_demo_trajectory[1].append(action_dict)
