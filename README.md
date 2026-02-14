# MimicGen

<p align="center">
  <img width="95.0%" src="docs/images/mimicgen.gif">
</p>

This repository contains the official release of data generation code, simulation environments, and datasets for the [CoRL 2023](https://www.corl2023.org/) paper "MimicGen: A Data Generation System for Scalable Robot Learning using Human Demonstrations". 

The released datasets contain over 48,000 task demonstrations across 12 tasks and the MimicGen data generation tool can create as many as you'd like.

Website: https://mimicgen.github.io

Paper: https://arxiv.org/abs/2310.17596

Documentation: https://mimicgen.github.io/docs/introduction/overview.html

For business inquiries, please submit this form: [NVIDIA Research Licensing](https://www.nvidia.com/en-us/research/inquiries/)

-------
## Installation Checklist

Based on [Installation](https://mimicgen.github.io/docs/introduction/installation.html):

### Requirements
- [ ] Mac OS X or Linux
- [ ] Python ≥ 3.6 (recommended 3.8)
- [ ] conda (or virtualenv)

### Install MimicGen
- [ ] Create env: `conda create -n mimicgen python=3.8` and `conda activate mimicgen`
- [ ] Clone repo and install: `pip install -e .`

### Additional Dependencies (from source)
- [ ] **robosuite** (optional, for repo examples): clone, `git checkout b9d8d3de5e3dfd1724f4a0e6555246c460407daa`, `pip install -e .`
- [ ] **robomimic** (required): clone, `git checkout d0b37cf214bd24fb590d182edb6384333f67b661`, `pip install -e .`
- [ ] **robosuite_task_zoo** (optional, Kitchen/Hammer): clone, `git checkout 74eab7f88214c21ca1ae8617c2b2f8d19718a9ed`, remove `install_requires` in its `setup.py` if needed, `pip install -e .`
- [ ] **mujoco**: `pip install mujoco==2.3.2` (required for robosuite; 2.3.2 recommended)
- [ ] **pygame** (optional): `pip install pygame` — only if using `annotate_subtasks` (e.g. `python -m mimicgen.scripts.annotate_subtasks`)

*This repo has `third_party/robosuite`, `third_party/robomimic`, and `third_party/robosuite-task-zoo` at the documented commits. If using those, install each with `pip install -e .` from their directories.*

### Test installation
- [ ] From repo root: `python -m mimicgen.scripts.demo_random_action`

### Docs (optional)
- [ ] `pip install -r requirements-docs.txt` to build docs locally

**Verify:** `third_party/` contains robosuite, robomimic, and robosuite-task-zoo at the commits above. After installing, from repo root run `python -m mimicgen.scripts.demo_random_action` to test. Use Python 3.8 for best compatibility (docs recommend 3.8; 3.13+ may need older deps).

### Continue in mimicgen conda env and repo folder

From your terminal (in the repo folder):

```bash
conda activate mimicgen
cd /path/to/mimicgen   # or just cd to this repo
```

Then either run the install script (if deps are not yet installed):

```bash
./scripts/install_in_conda_env.sh
```

Or run individual steps: `pip install -e third_party/robosuite`, `pip install -e third_party/robomimic`, `pip install mujoco==2.3.2`, `pip install -e .`. From repo root, test with `python -m mimicgen.scripts.demo_random_action`.

-------
## Getting Started Checklist

Based on [Getting Started](https://mimicgen.github.io/docs/tutorials/getting_started.html):

**Note:** Run all commands from the **repository root** (the directory that contains the `mimicgen` package folder). Use `python -m mimicgen.scripts.<name>` so paths work regardless of current directory. Script locations: shell helpers live in `scripts/` (repo root); Python entrypoints live in `mimicgen/scripts/`.

### Quick Data Generation Run

- [ ] **Step 1: Prepare source human dataset**
  - [ ] Download source demonstrations: `python -m mimicgen.scripts.download_datasets --dataset_type source --tasks square` (or from repo root: `python mimicgen/scripts/download_datasets.py ...`)
  - [ ] Add MimicGen annotations: `python -m mimicgen.scripts.prepare_src_dataset --dataset datasets/source/square.hdf5 --env_interface MG_Square --env_interface_type robosuite`
- [ ] **Step 2: Prepare data generation config**
  - [ ] Set `NUM_TRAJ = 10` and `GUARANTEE = False` in `mimicgen/scripts/generate_core_configs.py` (or use `--debug` in Step 3)
  - [ ] Run: `python -m mimicgen.scripts.generate_core_configs`
- [ ] **Step 3: Run data generation and view outputs**
  - [ ] Run: `python -m mimicgen.scripts.generate_dataset --config /tmp/core_configs/demo_src_square_task_D1.json --auto-remove-exp`
  - [ ] Check output folder (e.g. `/tmp/core_datasets/square/demo_src_square_task_D1`) for `demo.hdf5`, `important_stats.json`, playback videos

**Run from start (one script):** With `conda activate mimicgen` and from repo root: `./scripts/run_getting_started.sh` — does Step 1–3 (download square source → prepare → generate configs → run Square D1 data generation). Requires `NUM_TRAJ = 10` and `GUARANTEE = False` in `mimicgen/scripts/generate_core_configs.py` (already set for a quick run).

**Test full pipeline (demos → train → show output):** From repo root with `conda activate mimicgen` run:
```bash
./scripts/run_demos_train_show.sh
```
This runs: (1) download + prepare source (square), (2) generate Square D1 data, (3) generate training configs, (4) train a BC-RNN policy with robomimic, (5) run the trained agent and save a video to `/tmp/mimicgen_trained_rollout.mp4`, (6) open the video.

**Use existing human (source) datasets only:** To train on your current human data **without** downloading or MimicGen data generation:
```bash
./scripts/run_demos_train_show.sh --human-only
```
This uses `datasets/source/square.hdf5` by default. To use another HDF5:
```bash
SOURCE_DATASET=/path/to/your/source.hdf5 ./scripts/run_demos_train_show.sh --human-only
```
The script will prepare the source (add MimicGen annotations), write a BC-RNN training config for it, train, then run the agent and open the rollout video.

Other options: `--quick` (train 50 epochs only), `--skip-data` (use existing `/tmp` generated data, no data gen step), `--no-open` (do not open the video).

### `generate_dataset` command-line reference

From repo root: `python -m mimicgen.scripts.generate_dataset --config <path> [options]`

| Argument | Required | Description |
|----------|----------|-------------|
| `--config` | Yes | Path to the MimicGen config JSON (e.g. from `generate_core_configs`). |
| `--auto-remove-exp` | No | If the experiment output folder already exists, delete it and continue (no prompt). |
| `--debug` | No | Short debug run: 2 trials, 3 source demos, output under `/tmp/tmp_mimicgen`. |
| `--render` | No | Render each generation attempt on-screen (for watching / debugging). |
| `--video_path PATH` | No | Render attempts to a video file at `PATH` (cannot use with `--render`). |
| `--video_skip N` | No | When writing video, use every Nth frame (default: 5). |
| `--render_image_names NAME [NAME ...]` | No | Camera/image obs names for rendering (default: env-dependent). |
| `--pause_subtask` | No | Pause after every subtask (for debugging; use with `--render`). |
| `--source PATH` | No | Override source dataset path from the config. |
| `--task_name NAME` | No | Override task/environment name from the config. |
| `--folder PATH` | No | Override output folder from the config. |
| `--num_demos N` | No | Override number of demos to attempt from the config. |
| `--seed N` | No | Override random seed from the config. |

**Examples**

- Standard run (remove existing run if present):  
  `python -m mimicgen.scripts.generate_dataset --config /tmp/core_configs/demo_src_square_task_D1.json --auto-remove-exp`
- Quick sanity check:  
  `python -m mimicgen.scripts.generate_dataset --config /tmp/core_configs/demo_src_square_task_D1.json --debug`
- Watch on screen:  
  `python -m mimicgen.scripts.generate_dataset --config /tmp/core_configs/demo_src_square_task_D1.json --render`
- Override output folder and number of demos:  
  `python -m mimicgen.scripts.generate_dataset --config /tmp/core_configs/demo_src_square_task_D1.json --folder /tmp/my_square_run --num_demos 20 --auto-remove-exp`

-------
## Reproducing Published Experiments Checklist

Based on [Reproducing Experiments](https://mimicgen.github.io/docs/tutorials/reproducing_experiments.html):

**Option 1:** Download pre-generated datasets and run policy learning only → see [Datasets](https://mimicgen.github.io/docs/datasets/mimicgen_corl_2023.html).

**Option 2: Data generation then policy training**

- [ ] **Step 1: Prepare source human datasets**
  - [ ] Download all source (from repo root): `python -m mimicgen.scripts.download_datasets --dataset_type source --tasks all`
  - [ ] Prepare each for data gen: from repo root run `./scripts/run_prepare_all_src_datasets.sh` (or from `mimicgen/scripts/` run `./prepare_all_src_datasets.sh`)
- [ ] **Step 2: Prepare data generation configs**
  - [ ] In `mimicgen/scripts/generate_core_configs.py` set `NUM_TRAJ = 1000` and `GUARANTEE = True`
  - [ ] Run (from repo root): `python -m mimicgen.scripts.generate_core_configs` (prints config paths and `generate_dataset` command lines)
  - [ ] Optional (robot transfer): same for `mimicgen/scripts/generate_robot_transfer_configs.py`
- [ ] **Step 3: Run data generation**
  - [ ] Run each printed line from Step 2, e.g. `python -m mimicgen.scripts.generate_dataset --config /tmp/core_configs/...json --auto-remove-exp`
- [ ] **Step 4: Run policy training**
  - [ ] Generate training configs (from repo root): `python -m mimicgen.scripts.generate_core_training_configs` (and optionally `generate_robot_transfer_training_configs`)
  - [ ] Train with robomimic: use generated configs with `scripts/train.py` in the robomimic repo (BC-RNN for paper results)

**Run Step 1 from repo root:** `./scripts/run_prepare_all_src_datasets.sh` after downloading with `--tasks all`.

### Overview of Typical Data Generation Workflow

A typical MimicGen application has four steps (see [Getting Started](https://mimicgen.github.io/docs/tutorials/getting_started.html)).

**Step 1: Collect source demonstrations**

- Collect human demonstrations (e.g. via teleoperation). For robosuite, see [how robosuite demonstrations are collected](https://robosuite.org/docs/algorithms/demonstrations.html).
- Produce an **hdf5 compatible with robomimic** (often via a postprocessing script, e.g. [robosuite conversion](https://github.com/ARISE-Initiative/robomimic/blob/master/robomimic/scripts/conversion/convert_robosuite.py)).
- Ensure a **robomimic environment wrapper** exists for your simulator; env metadata in the hdf5 should point to it ([creating env wrappers](https://robomimic.github.io/docs/modules/environments.html)).

**Step 2: Prepare source demonstrations with additional annotations**

- Add MimicGen-needed info to the source hdf5:  
  `python -m mimicgen.scripts.prepare_src_dataset --dataset <path> --env_interface MG_<Task> --env_interface_type robosuite`
- This requires an **Environment Interface** for your framework (base) and task (subclass): action↔target poses, object name→pose, and optionally subtask termination heuristics. See [Data Generation for Custom Environments](https://mimicgen.github.io/docs/tutorials/datagen_custom.html).
- Optionally **manually segment subtasks** after preparation:  
  `python -m mimicgen.scripts.annotate_subtasks` (run after `prepare_src_dataset`).

**Step 3: Run data generation**

- Set up a MimicGen config (e.g. via `generate_core_configs` or [Launching Several Runs](https://mimicgen.github.io/docs/tutorials/launching_several.html)), then run:  
  `python -m mimicgen.scripts.generate_dataset --config <config.json> [--auto-remove-exp]`
- You can generate on different tasks, reset distributions, robot arms, or object instances ([Reproducing Experiments](https://mimicgen.github.io/docs/tutorials/reproducing_experiments.html)).

**Step 4: Run policy learning on generated data**

- Train a policy on the generated hdf5 (e.g. **Behavioral Cloning**). Data is robomimic-compatible; use robomimic’s training scripts.
- **Generate training configs** (from repo root):  
  `python -m mimicgen.scripts.generate_core_training_configs`  
  (uses `/tmp/core_datasets` by default; override with `--dataset_dir`, `--config_dir`, `--output_dir`.)
- **Train with robomimic** (from repo root). After `generate_core_training_configs`, configs live in `/tmp/core_train_configs/`. Example for Square D1 (BC-RNN, low-dim):  
  `python third_party/robomimic/robomimic/scripts/train.py --config /tmp/core_train_configs/bc_rnn_low_dim_ds_square_D1_seed_101.json`  
  Quick debug run: add `--debug`. To override dataset: `--dataset /path/to/demo.hdf5`.
- More examples: [Reproducing Experiments](https://mimicgen.github.io/docs/tutorials/reproducing_experiments.html) (BC-RNN, etc.).

-------
## Launching Several Data Generation Runs

Based on [Launching Several Runs](https://mimicgen.github.io/docs/tutorials/launching_several.html): configs are JSON; the repo uses robomimic’s `ConfigGenerator` and helpers in `mimicgen/utils/config_utils.py`. Modify these scripts to batch many configs; each prints generated config paths and the commands to run.

| Purpose | Scripts (under `mimicgen/scripts/`) |
|--------|-------------------------------------|
| **Data generation** | `generate_core_configs.py`, `generate_robot_transfer_configs.py` |
| **Policy learning** | `generate_core_training_configs.py`, `generate_robot_transfer_training_configs.py` |

See the tutorial for `make_generators`-style customization and global variables at the top of each file.

-------
## Task Visualizations

You can record **reset-distribution videos** for each task (see [Task Visualizations](https://mimicgen.github.io/docs/tutorials/task_visualizations.html)).

**MimicGen script (recommended)**  
- Run: `python -m mimicgen.scripts.get_reset_videos` (from repo root).  
- Optional: `--output_folder /path/to/vids` (default: `/tmp/mimicgen_reset_vids`). Optional: `--tasks square` or `--tasks square threading` to limit which tasks to visualize.
- To change the default folder or full task list, edit **`OUTPUT_FOLDER`** and **`DATASET_INFOS`** at the top of `mimicgen/scripts/get_reset_videos.py`.

**Using robosuite’s scripts**  
- MimicGen envs work with robosuite’s `demo_random_action.py` and `make_reset_video.py`.  
- In this repo, **`third_party/robosuite/robosuite/scripts/make_reset_video.py`** already has `import mimicgen` (in a try/except) so MimicGen environments are registered when you run it.  
- For **demo_random_action**, use the MimicGen wrapper so MimicGen envs are included:  
  `python -m mimicgen.scripts.demo_random_action` (from repo root).

**Pick and Place example**  
- After running `get_reset_videos --tasks pick_place`, the video is at **`/tmp/mimicgen_reset_vids/PickPlace_D0_Sawyer.mp4`** (10 resets, Sawyer, agentview).  
- To **see Pick and Place execute** (robot taking actions over time): `python -m mimicgen.scripts.run_pick_place_demo` — saves a rollout video to `/tmp/pick_place_execution.mp4`.  
- To **test Pick and Place with MimicGen’s dataset** (download source → prepare → generate data → train → rollout video): from repo root run **`./scripts/run_pick_place_train_show.sh`**. Uses the provided pick_place source data; options: `--quick` (50 epochs), `--skip-data`, `--no-open`. Output video: `/tmp/mimicgen_pick_place_rollout.mp4`.  
- To **see how 10 demos become a large dataset**, open **[docs/pick_place_overview.md](docs/pick_place_overview.md)** (process diagram + how to watch with `--render` or `--video_path`).  
- See **docs/pick_place_overview.md** for where Pick and Place is defined in the codebase, how the pipeline works, and the execution step loop.

-------
## Latest Updates
- [09/19/2024] **v1.0.1**: Datasets hosted only on Hugging Face (Google Drive deprecated)
- [07/09/2024] **v1.0.0**: Full code release, including data generation code
- [04/04/2024] **v0.1.1**: Dataset license changed to [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/), which is less restrictive (see [License](#license))
- [09/28/2023] **v0.1.0**: Initial code and paper release

-------

## Useful Documentation Links

Some helpful suggestions on useful documentation pages to view next:

- [Getting Started](https://mimicgen.github.io/docs/tutorials/getting_started.html)
- [Launching Several Data Generation Runs](https://mimicgen.github.io/docs/tutorials/launching_several.html)
- [Reproducing Published Experiments and Results](https://mimicgen.github.io/docs/tutorials/reproducing_experiments.html)
- [Data Generation for Custom Environments](https://mimicgen.github.io/docs/tutorials/datagen_custom.html)
- [Overview of MimicGen Codebase](https://mimicgen.github.io/docs/modules/overview.html)

## Troubleshooting

Please see the [troubleshooting](https://mimicgen.github.io/docs/miscellaneous/troubleshooting.html) section for common fixes, or submit an issue on our github page.

## License

The code is released under the [NVIDIA Source Code License](https://github.com/NVlabs/mimicgen/blob/main/LICENSE) and the datasets are released under [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Citation

Please cite [the MimicGen paper](https://arxiv.org/abs/2310.17596) if you use this code in your work:

```bibtex
@inproceedings{mandlekar2023mimicgen,
    title={MimicGen: A Data Generation System for Scalable Robot Learning using Human Demonstrations},
    author={Mandlekar, Ajay and Nasiriany, Soroush and Wen, Bowen and Akinola, Iretiayo and Narang, Yashraj and Fan, Linxi and Zhu, Yuke and Fox, Dieter},
    booktitle={7th Annual Conference on Robot Learning},
    year={2023}
}
```
