import numpy as np
import imitation.data.rollout as rollout

from stable_baselines3 import PPO
from stable_baselines3.common.callbacks import CheckpointCallback
from stable_baselines3.common.vec_env.vec_monitor import VecMonitor
from imitation.data import serialize
import argparse
import os
import pathlib
from typing import Callable
from godot_rl.core.utils import can_import
from godot_rl.wrappers.onnx.stable_baselines_export import export_model_as_onnx
from godot_rl.wrappers.stable_baselines_wrapper import StableBaselinesGodotEnv



parser = argparse.ArgumentParser(allow_abbrev=False)
parser.add_argument("--env_path", default=None, help="The Godot binary to use")
parser.add_argument("--traj_dir", default="logs/sb3", help="Experiment directory")
parser.add_argument("--resume_model_path", help="Path to a saved model to resume")
parser.add_argument("--timesteps", type=int, default=1_000_000, help="Training timesteps")
parser.add_argument("--viz", action="store_true", help="Visualize training")
parser.add_argument("--speedup", type=int, default=1, help="Physics speedup")
parser.add_argument("--n_parallel", type=int, default=1, help="Number of parallel environments")
args, extras = parser.parse_known_args()


# Environment setup
env = StableBaselinesGodotEnv(
    env_path=args.env_path,
    show_window=args.viz,
    n_parallel=args.n_parallel,
    speedup=args.speedup
)
env = VecMonitor(env)
# print("debug: ", dir(env.venv))

print(f"Loading model: {os.path.abspath(args.resume_model_path)}")
model = PPO.load(args.resume_model_path, env=env)

# print(model.policy)

transitions = rollout.generate_trajectories(
    policy=model.policy,
    venv=env.venv,
    # n_timesteps=100,
    sample_until=rollout.make_sample_until(min_timesteps=100),
    rng=np.random.default_rng(),
    # unwrap=False,
)
print(transitions)
# serialize.save(args.traj_dir, your_trajectories)

# python ../Python_training/generate_traj.py --traj_dir ./traj_gen/ --resume_model_path ../Training/ModelsCurriculum/Curr_2025-07-26_16-46-17.zip