import argparse
import json
import os
import pathlib
from math import log

import imitation.data
import numpy as np
from imitation.algorithms import bc
from imitation.algorithms.dagger import SimpleDAggerTrainer
from stable_baselines3 import PPO
from stable_baselines3.common.evaluation import evaluate_policy
from stable_baselines3.common.vec_env.vec_monitor import VecMonitor
from imitation.policies.serialize import load_policy
from imitation.data import rollout

import torch
import torch.optim as optim

from godot_rl.wrappers.onnx.stable_baselines_export import export_model_as_onnx
from godot_rl.wrappers.sbg_single_obs_wrapper import SBGSingleObsEnv
from godot_rl.wrappers.stable_baselines_wrapper import StableBaselinesGodotEnv

parser = argparse.ArgumentParser(allow_abbrev=False)
parser.add_argument("--env_path", default=None, type=str)
parser.add_argument("--demo_files", nargs="+", type=str)
parser.add_argument("--experiment_name", default="il_experiment", type=str)
parser.add_argument("--seed", type=int, default=0)
parser.add_argument("--save_model_path", default=None, type=str)
parser.add_argument("--onnx_export_path", default=None, type=str)
parser.add_argument("--viz", action="store_true", default=False)
parser.add_argument("--speedup", default=1, type=int)
parser.add_argument("--n_parallel", default=1, type=int)
parser.add_argument("--dagger_epochs", default=1, type=int)
parser.add_argument("--bc_epochs", default=0, type=int)
parser.add_argument("--expert", default=None, type=str)
parser.add_argument("--rl_timesteps", default=0, type=int)
parser.add_argument("--eval_episode_count", default=0, type=int)

args = parser.parse_args()

env = SBGSingleObsEnv(
    env_path=args.env_path,
    show_window=args.viz,
    seed=args.seed,
    n_parallel=args.n_parallel,
    speedup=args.speedup,
    obs_key="obs",
)
env = VecMonitor(env)

# Setup policy
policy_kwargs = dict(log_std_init=log(1.0))

learning_rate = 0.0003

"""learner = PPO(
        policy="MlpPolicy",
        # policy="MultiInputPolicy",
        env=env,
        verbose=2,
        n_steps=16,
        tensorboard_log=args.experiment_name,
        learning_rate=learning_rate,
        device='auto'
    )"""
learner = PPO(
    policy="MlpPolicy",
    env=env,
    verbose=2,
    n_steps=64,                  # much larger batch for better gradient estimate
    batch_size=64,                 # typical minibatch size
    n_epochs=10,                   # PPO update epochs per batch
    gamma=0.99,                    # typical discount factor
    gae_lambda=0.95,               # for GAE advantage calculation
    clip_range=0.2,                # PPO clipping range
    ent_coef=0.01,                 # encourage exploration
    vf_coef=0.5,                   # balance value/policy losses
    max_grad_norm=0.5,             # gradient clipping
    learning_rate=learning_rate,   # can be constant or a schedule
    tensorboard_log=args.experiment_name,
    device='auto'
)

# Load trajectories
trajectories = []
for file_path in args.demo_files:
    with open(file_path, "r") as file:
        data = json.load(file)
    for traj in data:
        if len(traj) >= 2:
            observations, actions = traj[0], traj[1]
            if actions and len(actions) > 0:
                trajectories.append(
                    imitation.data.rollout.types.Trajectory(
                        obs=np.array(observations),
                        acts=np.array(actions),
                        infos=None,
                        terminal=True,
                    )
                )


# Training
try:
    # BC Training
    if args.bc_epochs > 0:
        print("Starting BC Training:")
        rng = np.random.default_rng(args.seed)
        bc_trainer = bc.BC(
            observation_space=env.observation_space,
            action_space=env.action_space,
            demonstrations=trajectories,
            batch_size=64,
            rng=rng,
            optimizer_cls=optim.Adam,
            l2_weight=0.005,
            policy=learner.policy,
            device="auto",
        )
        bc_trainer.train(n_epochs=args.bc_epochs)

    # RL Fine-tuning
    if args.rl_timesteps > 0:
        print("Starting RL Fine-tuning:")
        learner.learn(args.rl_timesteps, progress_bar=True)



except KeyboardInterrupt:
    print("Training interrupted by user.")

# Cleanup
env.close()

# Evaluation
if args.eval_episode_count:
    print("Evaluating:")
    eval_env = make_env(viz=True)
    mean_reward, _ = evaluate_policy(learner, eval_env, n_eval_episodes=args.eval_episode_count)
    eval_env.close()
    print(f"Mean reward: {mean_reward}")

# Export models
if args.save_model_path:
    zip_save_path = pathlib.Path(args.save_model_path).with_suffix(".zip")
    print(f"Saving model to: {os.path.abspath(zip_save_path)}")
    learner.save(zip_save_path)

if args.onnx_export_path:
    path_onnx = pathlib.Path(args.onnx_export_path).with_suffix(".onnx")
    print(f"Exporting ONNX to: {os.path.abspath(path_onnx)}")
    export_model_as_onnx(learner, str(path_onnx), use_obs_array=True)




"""
else:
    # TODO implement this
    path_zip = pathlib.Path(args.expert)
    expert = PPO.load(path_zip, env=env)

    rng = np.random.default_rng(args.seed)
    rollouts = rollout.rollout(
        expert,
        env,
        rollout.make_sample_until(min_timesteps=None, min_episodes=50),
        rng = rng
    )
    print(rollouts)
    # trajectories = rollout.flatten_trajectories(rollouts)


    # DAgger Training
    if args.dagger_epochs > 0:
        # expert = load_policy("PPO", venv=env)
        path_zip = pathlib.Path(args.expert)
        expert = load_policy("ppo", venv=env, path=path_zip)

        #expert.observation_space = expert.observation_space["obs"]

        #print(expert.observation_space["obs"])
        #print(env.observation_space)

        bc_trainer = bc.BC(
            observation_space=env.observation_space,
            action_space=env.action_space,
            rng=np.random.default_rng(),
        )

        print("Starting DAgger Training:")
        dagger_trainer = SimpleDAggerTrainer(
            venv=env,
            expert_policy=expert,
            expert_trajs=trajectories,
            rng=np.random.default_rng(args.seed),
            bc_trainer=bc_trainer,
            scratch_dir=f"logs/{args.experiment_name}/dagger",
        )
        dagger_trainer.train(args.dagger_epochs)
"""