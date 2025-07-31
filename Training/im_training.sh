#!/bin/bash

BASE_EXPERIMENT_NAME="Imitation"
BASE_SAVE_PATH="./models/"
LOG_DIR="./logs/imitation_training/"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)

EXPERIMENT_NAME="${BASE_EXPERIMENT_NAME}_${TIMESTAMP}"
SAVE_PATH="${BASE_SAVE_PATH}${EXPERIMENT_NAME}.zip"
EXPERIMENT_DIR="${LOG_DIR}${EXPERIMENT_NAME}"

echo "Starting training with:"
echo "  Experiment Name: $EXPERIMENT_NAME"
echo "  Save Model Path: $SAVE_PATH"
echo "  Log Directory:   $EXPERIMENT_DIR"

# Launch the Python script with the calculated names
python ../Python_training/sb3_imitation.py \
  --demo_files ../ImitationLearning/Game_Test/demo_verdi_2025-07-28_22-24-26.json \
		../ImitationLearning/Game_Test/demo_verdi_2025-07-28_22-40-22.json \
  --bc_epochs 200 \
  --rl_timesteps 5_000_000 \
  --speedup 16 \
  --experiment_name="$EXPERIMENT_NAME" \
  --save_model_path="$SAVE_PATH" \
# demo per mappe curriculum
  # --demo_files ../ImitationLearning/demo_gheb_2025-07-28_15-29-33.json \
  #             ../ImitationLearning/demo_gheb_2025-07-28_15-34-15.json \
  #             ../ImitationLearning/demo_verdi_2025-07-28_15-36-39.json \
