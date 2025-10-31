#!/usr/bin/env python3
"""
Custom Stable Baselines 3 training script for Brains
Wrapper around godot-rl's SB3 integration with configurable timesteps
"""
import argparse
from godot_rl.wrappers.stable_baselines_wrapper import stable_baselines_training


class Args:
    """Simple args class to match godot-rl expectations"""
    def __init__(self, speedup=1, viz=False, env_path=None, experiment_dir=None, experiment_name="brains_training"):
        self.speedup = speedup
        self.viz = viz
        self.env_path = env_path
        self.experiment_dir = experiment_dir or "logs/sb3"
        self.experiment_name = experiment_name


def main():
    parser = argparse.ArgumentParser(description="Train Brains zombies using Stable Baselines 3")
    parser.add_argument("--timesteps", type=int, default=10_000_000,
                        help="Number of training timesteps (default: 10 million)")
    parser.add_argument("--speedup", type=int, default=1,
                        help="Physics speedup multiplier (default: 1)")
    parser.add_argument("--viz", action="store_true",
                        help="Visualize training")
    parser.add_argument("--env_path", type=str, default=None,
                        help="Path to exported Godot executable (optional)")
    parser.add_argument("--experiment_dir", type=str, default="logs/sb3",
                        help="Directory for tensorboard logs")
    parser.add_argument("--experiment_name", type=str, default="brains_training",
                        help="Name for this experiment")

    args_parsed = parser.parse_args()

    # Create args object for godot-rl
    args = Args(
        speedup=args_parsed.speedup,
        viz=args_parsed.viz,
        env_path=args_parsed.env_path,
        experiment_dir=args_parsed.experiment_dir,
        experiment_name=args_parsed.experiment_name
    )

    # Run training with specified timesteps
    print(f"Starting SB3 training for {args_parsed.timesteps:,} timesteps...")
    print(f"Speedup: {args_parsed.speedup}x")
    print(f"Visualization: {'Enabled' if args_parsed.viz else 'Disabled'}")

    stable_baselines_training(args, extras=[], n_steps=args_parsed.timesteps)


if __name__ == "__main__":
    main()
