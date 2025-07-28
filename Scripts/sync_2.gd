extends "res://addons/godot_rl_agents/sync.gd"
# File: sync_training_inference_recorder.gd
# Attach this script to the same node as the 'Sync' script in your scene.
# It extends the functionality via inheritance.
# Ensure the original 'Sync' script is named 'Sync.gd' or adjust the 'extends' line accordingly.

# Export variable to enable/disable recording during training-mode inference
@export var record_during_training_inference: bool = false

# Index of the agent within agents_training whose trajectory we want to record
# This assumes you might have multiple training agents, but want to record one.
# -1 means record the first agent found (index 0)
@export var training_inference_record_agent_index: int = 0

# --- New variables for recording ---
# We can reuse `demo_trajectories` and `current_demo_trajectory` from the parent
# if you want all demos saved in the same file. Otherwise, create new ones here.
# var demo_trajectories_training_inference: Array = []
# var current_training_inference_trajectory: Array = [[], []] # [obs, acts]

# Flag to track if we just sent an observation and are waiting for an action
var _awaiting_action_for_recording: bool = false
# Store the observation that was just sent, to be added to the trajectory with the next action
var _last_sent_obs_for_recording = null


func _ready():
	# Ensure parent _ready is called first
	await super._ready()
	# Additional setup can go here if needed after parent is ready


# --- Override functions to inject recording logic ---

# Override _send_env_info to potentially mark the start of an episode if recording
# (Though reset is usually the start, this might be called first)
# func _send_env_info():
# 	super._send_env_info() # Call parent logic first
# 	if record_during_training_inference and not _awaiting_action_for_recording:
# 		 # If we are starting and haven't sent an obs yet, this might be the initial setup.
# 		 # The actual first obs is usually sent in the 'reset' branch of _training_process.
# 		 # So, this might not be the best place unless you specifically need env info recorded.
# 		 pass

# Override handle_message to intercept actions and record them
func handle_message() -> bool:
	var handled: bool = super.handle_message() # Call parent logic first

	# If the parent handled the message, check if it was an 'action' message and we are recording
	if handled and record_during_training_inference:
		# We need to peek at the last message processed by _get_dict_json_message
		# This is a bit tricky without storing it. Let's re-get it carefully.
		# However, stream consumption makes this unreliable.
		# A better approach is to modify the logic *inside* the parent's handle_message branches.
		# Since we can't easily modify the parent, we need to find another hook.

		# The logic below is moved to the specific places in _training_process where obs are sent
		# and where actions are set.
		pass

	return handled


# Override _training_process to add recording hooks
func _training_process():
	if connected:
		get_tree().set_pause(true)
		if just_reset:
			just_reset = false
			var obs = _get_obs_from_agents(agents_training)
			var reply = {"type": "reset", "obs": obs}
			_send_dict_as_json_message(reply)

			# --- Recording Hook: Observation Sent (Reset) ---
			if record_during_training_inference:
				_record_observation_sent(obs)

			# this should go straight to getting the action and setting it checked the agent, no need to perform one physics tick
			get_tree().set_pause(false)
			return
		if need_to_send_obs:
			need_to_send_obs = false
			var reward = _get_reward_from_agents()
			var done = _get_done_from_agents()
			#_reset_agents_if_done() # Important: New obs is from next env instance
			var obs = _get_obs_from_agents(agents_training)
			var reply = {"type": "step", "obs": obs, "reward": reward, "done": done}
			_send_dict_as_json_message(reply)

			# --- Recording Hook: Observation Sent (Step) ---
			if record_during_training_inference:
				_record_observation_sent(obs)

		# --- Modify the part where actions are received and set ---
		# We need to intercept the 'action' message handling.
		# Since we can't easily override the internal logic of super.handle_message,
		# we can duplicate the relevant part here and add our logic.
		# This is a bit of a hack but necessary given the structure.

		# Poll for message manually to check type without consuming it fully in _get_dict_json_message
		# This is complex. Easier way: Copy the core logic of handle_message for 'action'
		# and add recording. We still call super.handle_message for other types.

		# Check if there's a message waiting
		if stream.get_available_bytes() > 0:
			stream.poll()
			if stream.get_status() == StreamPeerTCP.STATUS_CONNECTED:
				# Peek at the message type without fully consuming it.
				# This is difficult. Let's try a different approach:
				# Call the parent's handle_message and then check state.
				# We know actions are set via _set_agent_actions in the parent's 'action' handler.
				# We can override _set_agent_actions to record the actions *after* they are set.

				# Store state before calling parent
				var actions_were_set_before = need_to_send_obs # This flips after obs sent
				# Actually, need_to_send_obs indicates we are *waiting* to send obs,
				# and it's set to false *before* sending obs.
				# After sending obs, we wait for action. Before sending action, we receive it.
				# The flag change is not a good indicator.

				# Let parent handle the message
				var parent_handled = super.handle_message() # This might consume the action message

				# If parent handled it, and we sent an obs recently, the action should be the response.
				if parent_handled and record_during_training_inference and _awaiting_action_for_recording:
					# The action should now be set on agents_training.
					# Record it.
					_record_action_received()
					_awaiting_action_for_recording = false # Reset flag
					_last_sent_obs_for_recording = null

				return parent_handled # Return the result of the parent's handling

		# If no bytes or not handled, continue normally (though pause is set)
		# The parent's handle_message might be called again next frame if needed.
		# get_tree().set_pause(false) is called inside parent's action handler.

	# If not connected, parent does nothing, we do nothing.
	pass


# Override _set_agent_actions to record actions after they are set by the parent
# This is a cleaner hook point.
func _set_agent_actions(actions, agents: Array = all_agents):
	# Call the parent's logic first to actually set the actions on the agents
	super._set_agent_actions(actions, agents)

	# --- Recording Hook: Action Received and Set ---
	# This is called by the parent's handle_message when an 'action' message is processed.
	if record_during_training_inference and _awaiting_action_for_recording and agents == agents_training:
		# The actions array corresponds to agents_training
		_record_action_received_internal(actions)
		_awaiting_action_for_recording = false
		_last_sent_obs_for_recording = null


# --- New internal helper functions for recording ---

func _record_observation_sent(observations_array: Array):
	# observations_array is the result of _get_obs_from_agents(agents_training)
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

	# Store the observation. The corresponding action will come next.
	_last_sent_obs_for_recording = obs_dict["obs"]
	_awaiting_action_for_recording = true
	# The action will be recorded when _set_agent_actions is called.


func _record_action_received_internal(actions_array: Array):
	# This is called from _set_agent_actions override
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

	# Append the observation that was sent *before* this action was received
	current_demo_trajectory[0].append(_last_sent_obs_for_recording)
	# Append the action that was just received and set
	current_demo_trajectory[1].append(action_dict)

	# Check for terminal state *after* this action was taken
	# We need to check the 'done' status of the agent *after* the action was applied and the env stepped.
	# The 'done' status is sent back in the 'step' message *alongside* the *next* observation.
	# This is tricky to sync here. The 'done' associated with the obs-action pair recorded above
	# will be known when the *next* obs is sent (if the *previous* action led to done).
	# The parent script resets the agent if done. We can check if the agent *was* done
	# *before* it was reset. However, _get_done_from_agents sets done to false after reading.
	# We need to capture the done state at the right moment.

	# A simpler approach, consistent with the original demo recording:
	# Assume the trajectory ends when a 'done' is received in the step message.
	# Modify _training_process where the 'step' reply is sent to also check for done
	# and finalize the trajectory if needed. This requires storing the previous done state.

	# Let's add that logic to the step sending part in _training_process override.
	pass # Recording of obs/action pair is done


# Modify _training_process further to check for done and finalize trajectory
# This needs to be integrated into the step sending logic.
# Add this inside the `if need_to_send_obs:` block of your _training_process override, after sending the step message:
# ---
# if record_during_training_inference:
#     # Check if *any* agent is done (or specifically the recorded one)
#     # This check happens *after* the action was applied in the environment.
#     var dones: Array = _get_done_from_agents() # This also calls set_done_false() on agents if done
#
#     var recording_agent_idx = training_inference_record_agent_index
#     if recording_agent_idx == -1: recording_agent_idx = 0
#     if recording_agent_idx < dones.size():
#         var agent_was_done: bool = dones[recording_agent_idx] # This reflects the result of the *last* action
#
#         if agent_was_done:
#             # The action we just recorded led to a terminal state.
#             # The observation we just sent is the terminal one.
#             # Finalize the trajectory.
#             # Note: No action is recorded *for* the terminal observation itself.
#             demo_trajectories.append(current_demo_trajectory.duplicate(true))
#             print("[Sync Extension][Training Inference Recorder] Recorded episode (done) count: %d" % demo_trajectories.size())
#             current_demo_trajectory[0].clear()
#             current_demo_trajectory[1].clear()
#             # Reset recording state for next episode
#             _awaiting_action_for_recording = false
#             _last_sent_obs_for_recording = null
# ---
# Since we can't easily insert into the parent's function, we override the whole function
# and duplicate the logic, adding our parts. This is shown in the full override below.

# --- Full Override of _training_process with Recording Integrated ---
# This replaces the simpler override above.
func _training_process():
	if connected:
		get_tree().set_pause(true)
		if just_reset:
			just_reset = false
			var obs = _get_obs_from_agents(agents_training)
			var reply = {"type": "reset", "obs": obs}
			_send_dict_as_json_message(reply)

			# --- Recording Hook: Observation Sent (Reset) ---
			if record_during_training_inference:
				_record_observation_sent(obs)
				# Reset might signify the start of a new episode.
				# Ensure recording state is clean.
				_awaiting_action_for_recording = false
				_last_sent_obs_for_recording = null

			get_tree().set_pause(false)
			return
		if need_to_send_obs:
			need_to_send_obs = false
			var reward = _get_reward_from_agents()
			var done_flags_before_get = [] # Capture done state *before* _get_done_from_agents resets it
			for agent in agents_training:
				done_flags_before_get.append(agent.get_done())

			var done = _get_done_from_agents() # This calls set_done_false() if done
			# Note: After this call, agent.get_done() will be false even if it was true before.

			# Check for episode end for recording *before* sending the step message
			# because the 'done' in the step message indicates the result of the *previous* action.
			if record_during_training_inference:
				var recording_agent_idx = training_inference_record_agent_index
				if recording_agent_idx == -1: recording_agent_idx = 0
				if recording_agent_idx < done_flags_before_get.size():
					var agent_was_done_before_reset: bool = done_flags_before_get[recording_agent_idx]

					if agent_was_done_before_reset:
						# The action we were waiting for (corresponding to the previous obs)
						# led to a terminal state. The *previous* obs-action pair completed the episode.
						# Finalize the trajectory.
						# The obs just sent is the first obs of the *new* episode.
						demo_trajectories.append(current_demo_trajectory.duplicate(true))
						print("[Sync Extension][Training Inference Recorder] Recorded episode (done) count: %d" % demo_trajectories.size())
						current_demo_trajectory[0].clear()
						current_demo_trajectory[1].clear()
						# Reset recording state for the new episode that just started with this reset obs
						_awaiting_action_for_recording = false # Will be set true when this obs's action is awaited
						_last_sent_obs_for_recording = null

			var obs = _get_obs_from_agents(agents_training)
			var reply = {"type": "step", "obs": obs, "reward": reward, "done": done}
			_send_dict_as_json_message(reply)

			# --- Recording Hook: Observation Sent (Step) ---
			if record_during_training_inference:
				_record_observation_sent(obs)

		# Handle incoming messages (action, reset, close, call)
		# This part is tricky to intercept cleanly. We override _set_agent_actions instead.
		var handled = super.handle_message() # Let parent handle the message (e.g., 'action')

		# The _set_agent_actions override will handle recording the action
		# when it's called by the parent's 'action' message handler.

		# Ensure pause is released if needed (parent usually handles this)
		# get_tree().set_pause(false) is called inside parent's action handler.
	# If not connected, parent does nothing, we do nothing.
	pass
