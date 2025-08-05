import argparse
from stable_baselines3 import PPO
from stable_baselines3.common.vec_env.vec_monitor import VecMonitor
from stable_baselines3.common.evaluation import evaluate_policy
from godot_rl.wrappers.sbg_single_obs_wrapper import SBGSingleObsEnv
from godot_rl.wrappers.stable_baselines_wrapper import StableBaselinesGodotEnv

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--env_path",
        default=None,
        type=str,
        help="Path to the Godot binary. Omit for in-editor training."
    )
    parser.add_argument(
        "--model_path",
        required=True,
        type=str,
        help="Path to the trained SB3 model (.zip file)"
    )
    parser.add_argument(
        "--n_episodes",
        type=int,
        default=5_000,
        help="Number of episodes to evaluate"
    )
    parser.add_argument(
        "--speedup",
        type=int,
        default=1,
        help="Physics speedup factor"
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=0,
        help="Random seed"
    )

    args = parser.parse_args()

    # Create environment
    env = SBGSingleObsEnv(
        env_path=args.env_path,
        show_window=True,  # Always visualize during evaluation
        seed=args.seed,
        n_parallel=1,
        speedup=args.speedup,
        obs_key="obs"
    )
    env = VecMonitor(env)
    """
    env = StableBaselinesGodotEnv(
        env_path=args.env_path,
        show_window=True,
        seed=args.seed,
        n_parallel=1,
        speedup=args.speedup
    )
    env = VecMonitor(env)
    """
    # Load model
    model = PPO.load(args.model_path, env=env)

    # Evaluate
    mean_reward, std_reward = evaluate_policy(
        model,
        env,
        n_eval_episodes=args.n_episodes,
        deterministic=False
    )

    print(f"Mean reward = {mean_reward:.2f} +/- {std_reward:.2f}")

    env.close()

if __name__ == "__main__":
    main()