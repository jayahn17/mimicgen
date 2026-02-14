# Copyright (c) 2024 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
#
# Licensed under the NVIDIA Source Code License [see LICENSE for details].

"""
Run PickPlace_D0 for a fixed number of steps and save a video so you can see how it executes.
Usage (from repo root):
  python -m mimicgen.scripts.run_pick_place_demo
  python -m mimicgen.scripts.run_pick_place_demo --open          # save then open video in default player
  python -m mimicgen.scripts.run_pick_place_demo --live          # show live window (no video file)
  python -m mimicgen.scripts.run_pick_place_demo --steps 400 --output /tmp/my_pick_place.mp4 --robot Sawyer
"""
import argparse
import os
import subprocess
import sys

import imageio
import numpy as np

import mimicgen  # noqa: F401 - register MimicGen envs
import robosuite
from robosuite.controllers import load_controller_config


def open_video(path):
    """Open video file with the system default application."""
    path = os.path.abspath(path)
    if not os.path.isfile(path):
        return
    if sys.platform == "darwin":
        subprocess.run(["open", path], check=False)
    elif sys.platform == "linux":
        subprocess.run(["xdg-open", path], check=False)
    elif sys.platform == "win32":
        os.startfile(path)
    else:
        print("Open the video manually:", path)


def main():
    parser = argparse.ArgumentParser(description="Run PickPlace_D0 and save execution video.")
    parser.add_argument("--steps", type=int, default=300, help="Number of steps to run")
    parser.add_argument("--output", type=str, default="/tmp/pick_place_execution.mp4", help="Output video path")
    parser.add_argument("--robot", type=str, default="Panda", choices=["Panda", "Sawyer"], help="Robot to use")
    parser.add_argument("--fps", type=int, default=10, help="Video FPS")
    parser.add_argument("--seed", type=int, default=0, help="Random seed for reset and actions")
    parser.add_argument("--open", dest="open_video", action="store_true", help="Open the saved video in default player when done")
    parser.add_argument("--live", action="store_true", help="Show live viewer window instead of saving video (no file)")
    args = parser.parse_args()

    np.random.seed(args.seed)

    use_live = args.live
    # Create PickPlace_D0 (MimicGen variant with limited z-rotation)
    env = robosuite.make(
        env_name="PickPlace_D0",
        robots=args.robot,
        has_renderer=use_live,
        has_offscreen_renderer=not use_live,
        ignore_done=True,
        use_camera_obs=False,
        control_freq=20,
        controller_configs=load_controller_config(default_controller="OSC_POSE"),
    )

    env.reset()
    if use_live:
        env.viewer.set_camera(camera_id=0)
    low, high = env.action_spec

    # Record frames (only when not live)
    frames = [] if not use_live else None
    for t in range(args.steps):
        action = np.random.uniform(low, high)
        obs, reward, done, info = env.step(action)
        if use_live:
            env.render()
        else:
            img = env.sim.render(height=512, width=512, camera_name="agentview")[::-1]
            frames.append(img)

    env.close()

    if not use_live:
        os.makedirs(os.path.dirname(args.output) or ".", exist_ok=True)
        writer = imageio.get_writer(args.output, fps=args.fps)
        for f in frames:
            writer.append_data(f)
        writer.close()
        print("Saved execution video to:", os.path.abspath(args.output))
        if args.open_video:
            open_video(args.output)
    print("Steps:", args.steps, "| Robot:", args.robot, "| FPS:", args.fps if not use_live else "N/A (live)")


if __name__ == "__main__":
    main()
