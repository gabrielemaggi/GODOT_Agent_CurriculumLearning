#!/bin/bash

BASE_EXPERIMENT_NAME="Curriculum"
BASE_SAVE_PATH="./Models/" + ${BASE_EXPERIMENT_NAME} + "/"
LOG_DIR="./logs/curriculum_training/"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)

EXPERIMENT_NAME="${BASE_EXPERIMENT_NAME}_${TIMESTAMP}"
SAVE_PATH="${BASE_SAVE_PATH}_${TIMESTAMP}.zip"
EXPERIMENT_DIR="${LOG_DIR}/${EXPERIMENT_NAME}"

echo "Starting training with:"
echo "  Experiment Name: $EXPERIMENT_NAME"
echo "  Save Model Path: $SAVE_PATH"
echo "  Log Directory:   $EXPERIMENT_DIR"

# Launch the Python script with the calculated names
python ../Python_training/sb3_rl.py \
   --env_path=./Exe/Gym_Curr_Training.x86_64 \
   --timesteps=5000000 \
   --save_model_path="$SAVE_PATH" \
   --experiment_name="$EXPERIMENT_NAME" \
   --experiment_dir="$EXPERIMENT_DIR" \
   --speedup=16 \
   --n_parallel=8 \
   --save_checkpoint_frequency=50000 \
   --seed=4242 \
   --viz
