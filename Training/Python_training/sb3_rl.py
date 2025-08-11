import argparse
import os
import pathlib
from typing import Callable
from math import log
from stable_baselines3 import PPO
from stable_baselines3.common.callbacks import CheckpointCallback
from stable_baselines3.common.vec_env.vec_monitor import VecMonitor

from godot_rl.core.utils import can_import
from godot_rl.wrappers.onnx.stable_baselines_export import export_model_as_onnx
from godot_rl.wrappers.stable_baselines_wrapper import StableBaselinesGodotEnv
from godot_rl.wrappers.sbg_single_obs_wrapper import SBGSingleObsEnv

# Dependency warning
if can_import("ray"):
    print("WARNING, stable baselines and ray[rllib] are not compatible")

# Argument parsing
parser = argparse.ArgumentParser(allow_abbrev=False)
parser.add_argument("--env_path", default=None, help="The Godot binary to use")
parser.add_argument("--experiment_dir", default="logs/sb3", help="Experiment directory")
parser.add_argument("--experiment_name", default="experiment", help="Experiment name")
parser.add_argument("--seed", type=int, default=0, help="Random seed")
parser.add_argument("--resume_model_path", help="Path to a saved model to resume")
parser.add_argument("--save_model_path", help="Path to save the trained model")
parser.add_argument("--save_checkpoint_frequency", type=int, help="Save checkpoint every N steps")
parser.add_argument("--onnx_export_path", default="./Models/model.onnx", help="Export ONNX model to path")
parser.add_argument("--timesteps", type=int, default=1_000_000, help="Training timesteps")
parser.add_argument("--inference", action="store_true", help="Run inference instead of training")
parser.add_argument("--linear_lr_schedule", action="store_true", help="Use linear LR schedule")
parser.add_argument("--viz", action="store_true", help="Visualize training")
parser.add_argument("--speedup", type=int, default=1, help="Physics speedup")
parser.add_argument("--n_parallel", type=int, default=1, help="Number of parallel environments")
args, extras = parser.parse_known_args()

# Validation
if args.inference and not args.resume_model_path:
    parser.error("--inference requires --resume_model_path")

# Setup paths
path_checkpoint = os.path.join(args.experiment_dir, args.experiment_name + "_checkpoints")
abs_path_checkpoint = os.path.abspath(path_checkpoint)

if args.save_checkpoint_frequency and os.path.isdir(path_checkpoint):
    raise RuntimeError(f"Checkpoint dir {abs_path_checkpoint} exists. Use a different experiment name/dir.")

# Environment setup
"""
env = StableBaselinesGodotEnv(
    env_path=args.env_path,
    show_window=args.viz,
    seed=args.seed,
    n_parallel=args.n_parallel,
    speedup=args.speedup
)
env = VecMonitor(env)
"""
env = SBGSingleObsEnv(
    env_path=args.env_path,
    show_window=args.viz,
    seed=args.seed,
    n_parallel=args.n_parallel,
    speedup=args.speedup,
    obs_key="obs",
)

env = VecMonitor(env)


# Learning rate schedule
def linear_schedule(initial_value: float) -> Callable[[float], float]:
    return lambda progress_remaining: progress_remaining * initial_value


# Model setup
if args.resume_model_path:
    print(f"Loading model: {os.path.abspath(args.resume_model_path)}")
    model = PPO.load(args.resume_model_path, env=env, tensorboard_log=args.experiment_dir)
else:
    lr = linear_schedule(0.0003) if args.linear_lr_schedule else 0.0003
    policy_kwargs = dict(log_std_init=log(1.0))

    model = PPO(
        env=env,
        policy="MlpPolicy",
        batch_size=256,
        ent_coef=0.007,
        learning_rate=0.0002,
        n_steps=64,
        target_kl=0.02,
        n_epochs=5,
        policy_kwargs=policy_kwargs,
        verbose=2,
        tensorboard_log=f"logs/{args.experiment_name}",
        device="auto",
        # seed=args.seed // Not currently supported as stable_baselines_wrapper.py seed() method is not yet implemented.
    )

# Helper functions
def cleanup():
    # Save model
    if args.save_model_path:
        zip_save_path = pathlib.Path(args.save_model_path).with_suffix(".zip")
        print(f"Saving model to: {os.path.abspath(zip_save_path)}")
        model.save(zip_save_path)

    # Close environment
    try:
        print("closing env")
        env.close()
    except Exception as e:
        print(f"Exception while closing env: {e}")


# Main execution
if args.inference:
    obs = env.reset()
    for _ in range(args.timesteps):
        action, _ = model.predict(obs, deterministic=True)
        obs, _, _, _ = env.step(action)
else:
    learn_args = dict(total_timesteps=args.timesteps, tb_log_name=args.experiment_name)

    # Checkpoint callback
    if args.save_checkpoint_frequency:
        print(f"Checkpoint saving enabled. Checkpoints will be saved to: {abs_path_checkpoint}")
        checkpoint_callback = CheckpointCallback(
            save_freq=(args.save_checkpoint_frequency // env.num_envs),
            save_path=path_checkpoint,
            name_prefix=args.experiment_name,
        )
        learn_args["callback"] = checkpoint_callback

    # Training loop
    try:
        model.learn(**learn_args, progress_bar=True)
    except (KeyboardInterrupt, ConnectionError, ConnectionResetError):
        print("Training interrupted. Will save/export if paths were provided.")
    finally:
        cleanup()
