#!/bin/bash

# --- Usage ---
# To run this script, provide the parameters as command-line arguments:
# ./your_script_name.sh [TIMESTEPS] [RESUME_MODEL_PATH] [SAVE_MODEL_PATH] [EXPERIMENT_NAME]
#
# Example:
# ./your_script_name.sh 200_000 "./Models/my_model.zip" "./Models/new_model.zip" "my_new_experiment"
#
# If an argument is omitted, a default value will be used.
# For RESUME_MODEL_PATH, an empty string means no model will be resumed.

# --- Parameters (with default values) ---
# Number of timesteps for the training (default: 100_000)
TIMESTEPS="${1:-100_000}"

# Path to the model to resume training from (default: ./Models/avc_001_with_dyn_rew_2.zip)
# If you don't want to resume, pass an empty string "" as the second argument.
RESUME_MODEL_PATH="${2:-./Models/avc_001_with_dyn_rew_2.zip}"

# Path where the trained model will be saved (default: ./Models/avc_001_with_dyn_rew_2_curve_wreset.zip)
SAVE_MODEL_PATH="${3:-./Models/avc_001_with_dyn_rew_2_curve_wreset.zip}"

# Name of the experiment (default: new_collision_detection_curve_wreset)
EXPERIMENT_NAME="${4:-new_collision_detection_curve_wreset}"

# --- Command Execution ---
# Construct the base command
COMMAND="python Python_training/stable_baselines3_example.py"

# Add timesteps parameter
COMMAND+=" --timesteps=${TIMESTEPS}"

# Add resume model path if it's not empty
if [ -n "${RESUME_MODEL_PATH}" ]; then
    COMMAND+=" --resume_model_path=${RESUME_MODEL_PATH}"
fi

# Add save model path
COMMAND+=" --save_model_path=${SAVE_MODEL_PATH}"

# Add experiment name (ensure it's quoted to handle spaces)
COMMAND+=" --experiment_name=\"${EXPERIMENT_NAME}\""

# Display the parameters being used
echo "--- Script Parameters ---"
echo "TIMESTEPS: ${TIMESTEPS}"
echo "RESUME_MODEL_PATH: ${RESUME_MODEL_PATH}"
echo "SAVE_MODEL_PATH: ${SAVE_MODEL_PATH}"
echo "EXPERIMENT_NAME: ${EXPERIMENT_NAME}"
echo "-------------------------"

# Execute the command
echo "Executing command: ${COMMAND}"
eval "${COMMAND}"

# You can add error checking here if needed
if [ $? -eq 0 ]; then
    echo "Python script executed successfully."
else
    echo "Error: Python script execution failed."
fi

