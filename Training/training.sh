#!/bin/bash

# Base parameters
BASE_EXPERIMENT_NAME="curr"
BASE_SAVE_PATH="./Models/curr"
LOG_DIR="./log_dir_curr"

# Initialize counter
COUNTER=1

# Find next available experiment number
while true; do
    EXPERIMENT_NAME="${BASE_EXPERIMENT_NAME}_$(printf "%03d" $COUNTER)"
    SAVE_PATH="${BASE_SAVE_PATH}_$(printf "%03d" $COUNTER).zip"
    EXPERIMENT_DIR="${LOG_DIR}_$(printf "%03d" $COUNTER)"

    # Check if this save path or log dir already exists
    if [ ! -f "$SAVE_PATH" ] && [ ! -d "$EXPERIMENT_DIR" ]; then
        break
    fi
    ((COUNTER++))
done

echo "Starting training with:"
echo "  Experiment Name: $EXPERIMENT_NAME"
echo "  Save Model Path: $SAVE_PATH"
echo "  Log Directory:   $EXPERIMENT_DIR"

# Launch the Python script with calculated names
python ../Python_training/stable_baselines3_example.py \
    --env_path=./Exe/Gym.x86_64 \
    --timesteps=300000 \
    --save_model_path="$SAVE_PATH" \
    --experiment_name="$EXPERIMENT_NAME" \
    --experiment_dir="$EXPERIMENT_DIR" \
    --speedup=16 \
    --n_parallel=8 \
    --save_checkpoint_frequency=50000 \
    --viz
python ../Python_training/sb3_rl.py --save_model_path=./ModelsCurriculum/Curr_2025-07-27_10-02-57.zip --experiment_name=curriculum_2025-07-27_10-02-57_new_sensors --experiment_dir=./log_dir_curr_training_2 --speedup 16 --save_checkpoint_frequency=50_000 --onnx-export-path ./Models/model2025-07-27_10-02-57.onnx --seed 4242 --timesteps 5_000_000
