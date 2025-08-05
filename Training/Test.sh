#!/bin/bash

# =============================
# CONFIGURATION
# =============================
MODEL_DIR="/home/gabriele/Documents/UNI/Magistrale/ModelliSimulazione/Progetto/gym/Training/Models/Curriculum_NLastMap/"
LOG_FILE="test_logs/evaluation_results.csv"
N_EPISODES=100
SPEEDUP=16
SEED=4242
ENV_PATH="/home/gabriele/Documents/UNI/Magistrale/ModelliSimulazione/Progetto/gym/Training/Exe/Gym_Test_Scene2.x86_64"
# =============================
# CREATE LOG FILE HEADER IF MISSING
# =============================
if [ ! -f "$LOG_FILE" ]; then
    echo "model_path,n_episodes,speedup,seed,mean_reward,std_reward" > "$LOG_FILE"
fi

# =============================
# GET ALL .zip FILES IN MODEL_DIR
# =============================
MODEL_FILES=("$MODEL_DIR"/*.zip)
if [ ${#MODEL_FILES[@]} -eq 1 ] && [ ! -f "${MODEL_FILES[0]}" ]; then
    echo "No .zip files found in $MODEL_DIR"
    exit 1
fi

# =============================
# FUNCTION: Check if model was already evaluated
# =============================
was_evaluated() {
    local model_path="$1"
    grep -Fq "$model_path" "$LOG_FILE"
}

# =============================
# FUNCTION: Run evaluation and log result
# =============================
run_evaluation() {
    local model_path="$1"
    local n_episodes="$2"
    local speedup="$3"
    local seed="$4"
    local env_path="$5"
    echo "🚀 Evaluating model: $model_path"

    # Check if already logged
    if was_evaluated "$model_path"; then
        echo "⏩ Already evaluated: $model_path (skipping)"
        return 0
    fi

    # Run the Python script
    local result=$(python Python_training/sb3_test.py \
        --env_path "$env_path"\
        --model_path "$model_path" \
        --n_episodes "$n_episodes" \
        --speedup "$speedup" \
        --seed "$seed" \
        2>&1)

    # Extract mean and std reward (from last line of output)
    local mean_reward=$(echo "$result" | grep -oP "Mean reward = \K[0-9.]+")
    local std_reward=$(echo "$result" | grep -oP "\+/- \K[0-9.]+")

    # Check if parsing succeeded
    if [[ -z "$mean_reward" || -z "$std_reward" ]]; then
        echo "❌ Failed to parse result for $model_path"
        echo "$model_path,$n_episodes,$speedup,$seed,ERROR,ERROR" >> "$LOG_FILE"
        return 1
    fi

    # Log successful result
    echo "$model_path,$n_episodes,$speedup,$seed,$mean_reward,$std_reward" >> "$LOG_FILE"
    echo "✅ Saved result: $model_path → mean=$mean_reward, std=$std_reward"
}

# =============================
# MAIN LOOP: Process Each Model
# =============================
for model_file in "${MODEL_FILES[@]}"; do
    # Skip if not a file
    [ ! -f "$model_file" ] && continue

    # Extract basename for display (optional)
    model_name=$(basename "$model_file")

    # Run evaluation
    run_evaluation "$model_file" "$N_EPISODES" "$SPEEDUP" "$SEED" "$ENV_PATH"
done

echo "✅ All evaluations complete. Results saved to $LOG_FILE"
