# Copyright (c) 2024 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
#
# Licensed under the NVIDIA Source Code License [see LICENSE for details].

"""
Write a single robomimic BC-RNN training config that points to an existing (human) source dataset.
Used by run_demos_train_show.sh --human-only to train on datasets/source/ without MimicGen generation.

Usage (from repo root):
  python -m mimicgen.scripts.write_human_training_config --dataset /path/to/prepared.hdf5 --output /tmp/core_train_configs/bc_rnn_low_dim_human_square.json
"""
import argparse
import json
import os
import shutil
import tempfile

import robomimic
from robomimic.utils.hyperparam_utils import ConfigGenerator

import mimicgen.utils.config_utils as ConfigUtils

BASE_CONFIG = os.path.join(robomimic.__path__[0], "exps/templates/bc.json")
OUTPUT_DIR = "/tmp/core_training_results"
HORIZON = 400
SEED = 101


def main():
    parser = argparse.ArgumentParser(description="Write BC-RNN training config for human (source) dataset.")
    parser.add_argument("--dataset", type=str, required=True, help="Path to prepared source HDF5 (e.g. datasets/source/square.hdf5 after prepare_src_dataset)")
    parser.add_argument("--output", type=str, required=True, help="Output config JSON path")
    parser.add_argument("--output_dir", type=str, default=OUTPUT_DIR, help="train.output_dir in config")
    parser.add_argument("--horizon", type=int, default=HORIZON, help="Rollout horizon")
    parser.add_argument("--seed", type=int, default=SEED, help="Random seed")
    args = parser.parse_args()

    dataset_path = os.path.abspath(args.dataset)
    if not os.path.isfile(dataset_path):
        raise FileNotFoundError("Dataset not found: {}".format(dataset_path))

    with tempfile.TemporaryDirectory() as td:
        base_config = os.path.join(td, "bc.json")
        shutil.copy(BASE_CONFIG, base_config)
        gen = ConfigGenerator(
            base_config_file=base_config,
            script_file=os.path.join(td, "dummy.sh"),
            base_exp_name="bc_rnn_low_dim",
            generated_config_dir=td,
        )
        ConfigUtils.set_learning_settings_for_bc_rnn(
            generator=gen,
            group=-1,
            modality="low_dim",
            seq_length=10,
            low_dim_keys=["robot0_eef_pos", "robot0_eef_quat", "robot0_gripper_qpos", "object"],
        )
        gen.add_param(key="train.data", name="ds", group=0, values=[dataset_path], value_names=["human_square"])
        gen.add_param(key="experiment.rollout.horizon", name="", group=1, values=[args.horizon])
        gen.add_param(key="train.output_dir", name="", group=-1, values=[os.path.expanduser(args.output_dir)])
        gen.add_param(key="train.seed", name="seed", group=100000, values=[args.seed])
        gen.generate()

        # Single config produced
        jsons = [f for f in os.listdir(td) if f.endswith(".json")]
        if not jsons:
            raise RuntimeError("ConfigGenerator produced no JSON in {}".format(td))
        src = os.path.join(td, jsons[0])
        out_path = os.path.abspath(args.output)
        os.makedirs(os.path.dirname(out_path) or ".", exist_ok=True)
        shutil.copy(src, out_path)
        print("Wrote config:", out_path)
        # Ensure experiment name is deterministic for script to find checkpoint dir
        with open(out_path) as f:
            c = json.load(f)
        c["experiment"]["name"] = "bc_rnn_low_dim_ds_human_square_seed_{}".format(args.seed)
        with open(out_path, "w") as f:
            json.dump(c, f, indent=4)
        print("Experiment name:", c["experiment"]["name"])


if __name__ == "__main__":
    main()
