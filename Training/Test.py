import os
import json
import math
from pathlib import Path
from stable_baselines3 import PPO
from stable_baselines3.common.vec_env.vec_monitor import VecMonitor
from stable_baselines3.common.evaluation import evaluate_policy
from godot_rl.wrappers.sbg_single_obs_wrapper import SBGSingleObsEnv

# === Configuration ===
MODEL_DIR = "./Models/Imitation/"
LOG_FILE = "test_logs/evaluation_results_Im_map_2.json"
N_EPISODES = 100
SPEEDUP = 16
SEED = 4242
ENV_PATH = "./Exe/Gym_Test_Scene2.x86_64"
N_RUNS = 10

os.makedirs(os.path.dirname(LOG_FILE), exist_ok=True)

def initialize_log_file():
    """Initialize the log file with empty structure if it doesn't exist"""
    if not os.path.isfile(LOG_FILE):
        with open(LOG_FILE, "w") as f:
            json.dump({"models": []}, f)

def load_existing_results():
    """Load existing results from log file"""
    if os.path.isfile(LOG_FILE):
        try:
            with open(LOG_FILE, "r") as f:
                data = json.load(f)
                return data.get("models", [])
        except (json.JSONDecodeError, KeyError):
            return []
    return []

def save_results(results):
    """Save results to log file"""
    with open(LOG_FILE, "w") as f:
        json.dump({"models": results}, f, indent=4)

def evaluate_model(model_path, n_episodes, speedup, seed, env_path):
    print(f"Evaluating model: {model_path} (seed={seed})")

    try:
        # Create environment
        env = SBGSingleObsEnv(
            env_path=env_path,
            show_window=False,
            seed=seed,
            n_parallel=1,
            speedup=speedup,
            obs_key="obs"
        )
        env = VecMonitor(env)

        # Load model
        model = PPO.load(model_path, env=env)

        # Evaluate
        mean_reward, std_reward = evaluate_policy(
            model,
            env,
            n_eval_episodes=n_episodes,
            deterministic=False
        )

        env.close()
        return mean_reward, std_reward

    except Exception as e:
        print(f"Failed to evaluate model {model_path} with seed {seed}: {e}")
        return None

# === Main Evaluation Loop ===
initialize_log_file()
all_models_data = load_existing_results()

model_files = list(Path(MODEL_DIR).glob("*.zip"))
if not model_files:
    print(f"No .zip files found in {MODEL_DIR}")
else:
    for model_file in model_files:
        model_path = str(model_file)
        runs = []
        mean_rewards = []

        for i in range(N_RUNS):
            seed = SEED + i
            result = evaluate_model(model_path, N_EPISODES, SPEEDUP, seed, ENV_PATH)
            if result is None:
                continue
            mean_reward, std_reward = result
            runs.append({
                "seed": seed,
                "mean_reward": float(mean_reward),  # Ensure float serialization
                "std_reward": float(std_reward)     # Ensure float serialization
            })
            mean_rewards.append(float(mean_reward))

        if mean_rewards:
            overall_mean = sum(mean_rewards) / len(mean_rewards)
            variance = sum((r - overall_mean) ** 2 for r in mean_rewards) / len(mean_rewards)
            overall_std = math.sqrt(variance)
        else:
            print(f"Skipping model {model_path} due to no successful evaluations.")
            continue

        model_data = {
            "model_path": model_path,
            "n_episodes": int(N_EPISODES),
            "speedup": int(SPEEDUP),
            "runs": runs,
            "overall_mean": float(overall_mean),
            "overall_std": float(overall_std)
        }

        all_models_data.append(model_data)

    save_results(all_models_data)
    print(f"All evaluations complete. Results saved to {LOG_FILE}")
