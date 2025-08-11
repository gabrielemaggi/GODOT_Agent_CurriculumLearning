#!/bin/bash

MODEL_DIR="./Models/Selected/"
LOG_FILE="test_logs/Test_CL-RL-IL_map1_1.csv"
N_EPISODES=100
SPEEDUP=16
SEED=4242
ENV_PATH="./Exe/Gym_Test_Scene1.x86_64"

if [ ! -f "$LOG_FILE" ]; then
    echo "model_path,n_episodes,speedup,seed,mean_reward,std_reward" > "$LOG_FILE"
fi

MODEL_FILES=("$MODEL_DIR"/*.zip)
if [ ${#MODEL_FILES[@]} -eq 1 ] && [ ! -f "${MODEL_FILES[0]}" ]; then
    echo "No .zip files found in $MODEL_DIR"
    exit 1
fi

was_evaluated() {
    local model_path="$1"
    grep -Fq "$model_path" "$LOG_FILE"
}

run_evaluation() {
    local model_path="$1"
    local n_episodes="$2"
    local speedup="$3"
    local seed="$4"
    local env_path="$5"
    echo "Evaluating model: $model_path"

    if was_evaluated "$model_path"; then
        echo "Already evaluated: $model_path (skipping)"
        return 0
    fi

    local result=$(python Python_training/sb3_test.py \
        --env_path "$env_path" \
        --model_path "$model_path" \
        --n_episodes "$n_episodes" \
        --speedup "$speedup" \
        --seed "$seed" \
        2>&1)

    local mean_reward=$(echo "$result" | grep -oP "Mean reward = \K[0-9.]+")
    local std_reward=$(echo "$result" | grep -oP "\+/- \K[0-9.]+")

    if [[ -z "$mean_reward" || -z "$std_reward" ]]; then
        echo "Failed to parse result for $model_path"
        echo "$model_path,$n_episodes,$speedup,$seed,ERROR,ERROR" >> "$LOG_FILE"
        return 1
    fi

    echo "$model_path,$n_episodes,$speedup,$seed,$mean_reward,$std_reward" >> "$LOG_FILE"
    echo "Saved result: $model_path → mean=$mean_reward, std=$std_reward"
}

for model_file in "${MODEL_FILES[@]}"; do
    [ ! -f "$model_file" ] && continue
    model_name=$(basename "$model_file")
    run_evaluation "$model_file" "$N_EPISODES" "$SPEEDUP" "$SEED" "$ENV_PATH"
done

echo "All evaluations complete. Results saved to $LOG_FILE"