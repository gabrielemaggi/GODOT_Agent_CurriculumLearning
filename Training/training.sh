#!/bin/bash

BASE_EXPERIMENT_NAME="Curriculum_NLastMap"
BASE_SAVE_PATH="./Models/${BASE_EXPERIMENT_NAME}/"
LOG_DIR="./logs/${BASE_EXPERIMENT_NAME}/"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)

EXPERIMENT_NAME="${BASE_EXPERIMENT_NAME}_${TIMESTAMP}"
SAVE_PATH="${BASE_SAVE_PATH}_${TIMESTAMP}.zip"
EXPERIMENT_DIR="${LOG_DIR}/${EXPERIMENT_NAME}"

echo "Starting training with:"
echo "  Experiment Name: $EXPERIMENT_NAME"
echo "  Save Model Path: $SAVE_PATH"
echo "  Log Directory:   $EXPERIMENT_DIR"

# Launch the Python script with the calculated names
python ./Python_training/sb3_rl.py \
   --timesteps=5_000_000 \
   --save_model_path="$SAVE_PATH" \
   --experiment_name="$EXPERIMENT_NAME" \
   --experiment_dir="$EXPERIMENT_DIR" \
   --speedup=30 \
   --n_parallel=1 \
   --save_checkpoint_frequency=50000 \
   --viz
   # --env_path=./Exe/Gym_Curr_Training.x86_64 \
