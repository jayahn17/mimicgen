# Pick and Place — Code Locations and How It Works

## How 10 demos become a large dataset (process overview)

MimicGen turns **10 human Pick and Place demos** into many new trajectories by **reusing and recombining segments** in new scenes. Below: process diagram, step-by-step, and how to watch it.

### Process diagram

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  SOURCE: 10 human demos (pick_place.hdf5)                                        │
│  Each demo = 8 segments: grasp_milk → place_milk → grasp_cereal → ... → place_can│
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
                    parse_source_dataset (grasp/place 0→1 = segment end)
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  Per-demo segment boundaries: [start, end] for each of 8 subtasks                │
│  Waypoints = EEF poses + gripper in each segment (from demo actions → target pose)│
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
          ┌─────────────────────────────┴─────────────────────────────┐
          │  FOR EACH NEW TRAJECTORY (repeat NUM_TRAJ times)            │
          └─────────────────────────────┬─────────────────────────────┘
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  1. env.reset()  →  New scene (milk, cereal, bread, can in new poses in bin)     │
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
          ┌─────────────────────────────┴─────────────────────────────┐
          │  FOR EACH SUBTASK in order (e.g. grasp_milk, place_milk, …)│
          └─────────────────────────────┬─────────────────────────────┘
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  2. SELECT source segment                                                        │
│     Among 10 demos' segments for this subtask, pick one (e.g. nearest-neighbor   │
│     in object space to current object pose).                                     │
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  3. TRANSFORM waypoints (object-centric)                                         │
│     Source EEF poses → relative to source object → apply to current object pose.│
│     Same "relative motion" as in the demo, in the new scene.                     │
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  4. INTERPOLATE from current robot pose to first transformed waypoint            │
│     Then append full transformed segment → waypoint sequence.                    │
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  5. EXECUTE each waypoint: target_pose_to_action → env.step(action)              │
│     Record states, obs, actions → new trajectory data.                           │
└─────────────────────────────────────────────────────────────────────────────────┘
                                        │
          ┌─────────────────────────────┴─────────────────────────────┘
          │  Next subtask (or next trajectory if all 8 done)          │
          └─────────────────────────────┬─────────────────────────────┘
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│  OUTPUT: Many new trajectories in /tmp/core_datasets/pick_place/.../demo.hdf5   │
│  (Same 10 demos reused; each new trajectory = new scene + recombined segments.)  │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### Step-by-step (one new trajectory)

| Step | What happens | Code / config |
|------|----------------|---------------|
| **Offline** | Load 10 demos; find first 0→1 for each grasp_* / place_* → segment boundaries. | `parse_source_dataset` in `mimicgen/utils/file_utils.py` |
| **Offline** | Store per-demo waypoints (EEF + gripper) for each segment. | `DatagenInfo`, `src_subtask_indices` in data generator |
| **1** | `env.reset()`: new object poses (milk, cereal, bread, can). | `generate_dataset` → `env.reset()` |
| **2** | For subtask e.g. grasp_milk: pick which of the 10 demos' "grasp_milk" segments to use (e.g. nearest-neighbor to current milk pose). | `select_source_demo` in `mimicgen/datagen/data_generator.py`; strategy in `selection_strategy.py` |
| **3** | Transform that segment's waypoints: relative to source milk → relative to current milk. | `transform_source_data_segment_using_object_pose` in `mimicgen/utils/pose_utils.py` |
| **4** | Build trajectory: interpolate from current EEF to first waypoint, then append transformed segment. | `WaypointTrajectory.merge(..., num_steps_interp=5)` in `mimicgen/datagen/waypoint.py` |
| **5** | For each waypoint: `target_pose_to_action(pose)` → action; `env.step(action)`; record. | `WaypointTrajectory.execute` in `mimicgen/datagen/waypoint.py` |
| **Repeat** | Do steps 2–5 for place_milk, grasp_cereal, place_cereal, grasp_bread, place_bread, grasp_can, place_can. | Loop over subtasks in `DataGenerator.generate` |
| **Repeat** | Do full trajectory loop again for next trajectory (new reset) until you have NUM_TRAJ trajectories. | `generate_dataset` loop |

### How to watch the process

To **see** the robot executing this process (new scene, then segment-by-segment replay):

**On-screen (watch one run):**
```bash
python -m mimicgen.scripts.generate_dataset \
  --config /tmp/core_configs/demo_src_pick_place_task_D0.json \
  --render \
  --num_demos 2
```

**Save to video file:**
```bash
python -m mimicgen.scripts.generate_dataset \
  --config /tmp/core_configs/demo_src_pick_place_task_D0.json \
  --video_path /tmp/mimicgen_pick_place_generation.mp4 \
  --video_skip 5 \
  --num_demos 2
```
Then open `/tmp/mimicgen_pick_place_generation.mp4`. Use `--num_demos 2` for a short run; omit it to use the config default (e.g. 10 attempts).

---

## Testing Pick and Place with MimicGen’s dataset

From repo root with `conda activate mimicgen` you can run the full pipeline (download source → prepare → generate data → train BC-RNN → run trained agent → save and open video):

```bash
./scripts/run_pick_place_train_show.sh
```

This uses the **MimicGen-provided** pick_place source dataset (`datasets/source/pick_place.hdf5` after download). Options: `--quick` (train 50 epochs only), `--skip-data` (use existing `/tmp/core_datasets/pick_place/...`), `--no-open` (do not open the video). The rollout video is saved to **`/tmp/mimicgen_pick_place_rollout.mp4`**.

---

## Video

A **reset-distribution video** for Pick and Place was generated at:

```
/tmp/mimicgen_reset_vids/PickPlace_D0_Sawyer.mp4
```

It shows 10 random initial configurations (resets) of the PickPlace_D0 task with the Sawyer robot — each frame is one `env.reset()` from the "agentview" camera at 5 fps.

To regenerate it (from repo root, with `conda activate mimicgen`):

```bash
python -m mimicgen.scripts.get_reset_videos --tasks pick_place --output_folder /tmp/mimicgen_reset_vids
```

---

## Where Pick and Place Lives in the Codebase

| What | File / location |
|------|------------------|
| **MimicGen env (reset distribution)** | `mimicgen/envs/robosuite/pick_place.py` — defines `PickPlace_D0` (subclass of robosuite `PickPlace` with z_rotation limited to 0–90°) |
| **Base robosuite task** | `third_party/robosuite/robosuite/environments/manipulation/pick_place.py` — `PickPlace` (pick milk, cereal, bread, can and place in bins) |
| **Environment interface (MimicGen)** | `mimicgen/env_interfaces/robosuite.py` — class `MG_PickPlace`: object poses (milk, cereal, bread, can) and subtask termination signals (grasp/place) |
| **Task config (subtask spec)** | `mimicgen/configs/robosuite.py` — `PickPlace_Config`: 8 subtasks (grasp/place for each of milk, cereal, bread, can) |
| **Template config JSON** | `mimicgen/exps/templates/robosuite/pick_place.json` |
| **Core config generator** | `mimicgen/scripts/generate_core_configs.py` — `pick_place` in `BASE_CONFIGS` and `make_generators` (source: `pick_place.hdf5`, task: `PickPlace_D0`) |
| **Reset video script** | `mimicgen/scripts/get_reset_videos.py` — `DATASET_INFOS` entry for `pick_place`: env `PickPlace_D0`, robot Sawyer |

---

## How the Code Works

### 1. Task and reset distribution

- **robosuite** defines the base **PickPlace** task: table with four objects (milk, cereal, bread, can) and bins; the robot must pick each and place it in the correct bin.
- **MimicGen** adds **PickPlace_D0** in `mimicgen/envs/robosuite/pick_place.py`: same task but object z-rotation at reset is restricted to `(0, π/2)` instead of full 360°, making initial configurations slightly easier.

### 2. Environment interface (for data generation)

- **MG_PickPlace** in `mimicgen/env_interfaces/robosuite.py`:
  - **get_object_poses()**: returns 4×4 pose matrices for milk, cereal, bread, can so MimicGen can do object-centric selection.
  - **get_subtask_term_signals()**: returns when each “grasp” and “place” subtask is done (e.g. `grasp_milk`, `place_milk`, …). MimicGen uses these to split source demos into subtasks and to know when a subtask ends during generation.

### 3. Subtask spec (config)

- **PickPlace_Config** in `mimicgen/configs/robosuite.py` defines 8 subtasks in order:
  - For each object (milk, cereal, bread, can): one “grasp” subtask (object-centric, term signal e.g. `grasp_milk`) and one “place” subtask (term signal e.g. `place_milk`; last one has no term signal). Selection, noise, and interpolation are set per subtask.

### 4. Reset video script

- **get_reset_videos.py**:
  - Imports **mimicgen** so `PickPlace_D0` is registered in `robosuite.ALL_ENVIRONMENTS`.
  - For the `pick_place` entry in **DATASET_INFOS** it calls **make_reset_video()** once per (env, robot): here only `PickPlace_D0` with **Sawyer**.
  - **make_reset_video()** creates the env with `robosuite.make(env_name=..., robots=..., has_offscreen_renderer=True)`, then loops `num_frames` times (default 10): each iteration calls `env.reset()` and renders one frame from the `agentview` camera (512×512) into an imageio writer, producing the MP4.

So: **Pick and Place** is the robosuite pick-place task; MimicGen adds a D0 variant, an env interface for object poses and grasp/place signals, and a task spec with 8 subtasks; the video you have is 10 random resets of that D0 env with Sawyer, rendered from the agent camera.

---

## Seeing Pick and Place Execute (rollout video)

To **watch the task run** (robot taking actions over time, not just resets), use:

```bash
python -m mimicgen.scripts.run_pick_place_demo
```

This runs **PickPlace_D0** for 300 steps with random actions and saves a video to `/tmp/pick_place_execution.mp4`.

**Visualize the result:**

- **Open the video after saving:**  
  `python -m mimicgen.scripts.run_pick_place_demo --open`  
  Saves the video, then opens it in your default player (e.g. QuickTime on macOS).
- **Watch live in a window:**  
  `python -m mimicgen.scripts.run_pick_place_demo --live`  
  Shows the simulation in an on-screen viewer (no video file; requires a display).
- **Open an already-saved file (macOS):**  
  `open /tmp/pick_place_execution.mp4`

Options:

| Option | Default | Description |
|--------|--------|-------------|
| `--steps` | 300 | Number of environment steps |
| `--output` | `/tmp/pick_place_execution.mp4` | Output video path |
| `--robot` | Panda | Robot: `Panda` or `Sawyer` |
| `--fps` | 10 | Video frame rate |
| `--seed` | 0 | Random seed for reset and actions |
| `--open` | off | Open the saved video in default player when done |
| `--live` | off | Show live viewer window (no video file) |

Example with Sawyer and a longer run:

```bash
python -m mimicgen.scripts.run_pick_place_demo --steps 400 --output /tmp/pick_place_sawyer.mp4 --robot Sawyer
```

---

## How execution works (code flow)

1. **Create env**  
   `robosuite.make(env_name="PickPlace_D0", robots=..., has_offscreen_renderer=True)`  
   Builds the MuJoCo model (table, bins, objects, robot) and the OSC_POSE controller.

2. **Reset**  
   `env.reset()`  
   - Samples object placements (and z-rotation in D0 range).  
   - Sets robot to initial joint positions.  
   - Returns the first observation.

3. **Step loop**  
   Each `env.step(action)`:
   - **Action**: 7-D (or 8-D with gripper) for OSC_POSE: delta position/orientation (and gripper open/close).
   - **Simulation**: Controller turns the action into joint torques; MuJoCo steps the physics.
   - **Reward**: In `PickPlace.reward()` (in `third_party/robosuite/robosuite/environments/manipulation/pick_place.py`), `_check_success()` updates which objects are in the correct bins; reward is the count of objects in correct bins (plus optional shaping).
   - **Done**: Optional horizon or early termination; with `ignore_done=True` the demo script never stops on done.

4. **Rendering**  
   For the saved video, each step we call `env.sim.render(..., camera_name="agentview")` and append the frame; imageio writes the MP4.

---

## How grasping works (logic, waypoints, details)

The **environment does not implement “how to grasp”** — it only defines the task, detects when a grasp (or place) happens, and gives rewards. The actual motion (reach → grasp → lift → place) comes from either **human demos** (replayed or used as waypoints) or a **learned policy**.

### 1. Grasp detection (when does “grasp milk” become true?)

Defined in **`third_party/robosuite/robosuite/environments/manipulation/manipulation_env.py`**:

- **`_check_grasp(gripper, object_geoms)`**  
  Returns `True` only if **both** gripper finger groups are in contact with the object:
  - **Left fingerpad** geoms must be in contact with **at least one** of the object’s `contact_geoms`.
  - **Right fingerpad** geoms must also be in contact with at least one of those geoms.
- Contact is read from **MuJoCo**: `sim.data.contact`; for each contact, it checks whether `geom1`/`geom2` belong to the gripper groups and to the object (`robosuite.utils.sim_utils.check_contact`).

So “grasp milk” is **purely contact-based**: no pose or force threshold — if both fingerpads touch the milk’s contact geoms, the env (and MimicGen’s `get_subtask_term_signals()`) consider the grasp subtask done.

### 2. Reward stages (reaching, grasping, lifting, hovering)

In **`pick_place.py`**, **`staged_rewards()`** defines four stages used for **reward shaping** (and for understanding the intended sequence):

| Stage    | Meaning | Where in code | Rough formula |
|----------|--------|----------------|----------------|
| **Reaching** | Arm gets close to an object | `_gripper_to_target` (distance gripper ↔ object) | `(1 - tanh(10 * d)) * 0.1` |
| **Grasping** | Gripper is grasping an object | `_check_grasp(...)` | `0.35` if True else `0` |
| **Lifting** | Object is lifted toward bin height | Object z vs `bin2_pos[2] + 0.25` | `0.35 + (1 - tanh(15 * z_dist)) * 0.15` (only if grasping) |
| **Hovering** | Object is above the correct bin | Object xy vs target bin, then distance | Staged by “above bin” vs not; max over objects |

- **`_gripper_to_target`** (same file, base manipulation_env): distance from gripper **grip_site** to target body/site/geom; used for reaching reward and for “object far from gripper” in `_check_success` (so object-in-bin only counts when gripper has released).

These stages describe **what we want the robot to do**, not **how** to do it; the policy or the replayed waypoints produce the actual motion.

### 3. Who actually moves the robot (no built-in waypoints in the env)

- **During data generation (MimicGen):**  
  Motions come from **source demonstrations**. The data generator:
  - Splits each source demo into **subtask segments** using `get_subtask_term_signals()` (e.g. first 0→1 on `grasp_milk` defines the “grasp milk” segment).
  - For each subtask it gets **EEF poses** and **gripper actions** for that segment from the source demo.
  - Converts those into **waypoints** (pose + gripper), then **transforms** them object-centrically (see below) and **interpolates** between waypoints.
  - Each waypoint is turned into an **action** via `target_pose_to_action` and sent to `env.step(action)` — so the “grasp milk” motion is the replayed (and transformed) human motion, not a hand-coded path in the env.

- **During policy evaluation / demos:**  
  A **learned policy** (e.g. BC from MimicGen data) or **random actions** produce the action each step. The env only checks contacts and rewards; it does not contain any “grasp waypoint” or “reach waypoint” logic.

So: **there are no waypoints or grasp logic inside `robosuite.environments.manipulation.pick_place`** — only task setup, contact-based grasp/place detection, and reward.

### 4. Waypoints and execution (MimicGen data generation)

Waypoints are **6-DoF EEF poses + gripper action** per timestep:

- **Definition:** `mimicgen/datagen/waypoint.py` — **`Waypoint`**: 4×4 `pose`, `gripper_action`, optional `noise`. **`WaypointSequence`** / **`WaypointTrajectory`** are sequences of waypoints.
- **Source of poses:**  
  For a subtask (e.g. “grasp milk”), the generator takes the **source demo segment** for that subtask (from the 0→1 transition of `grasp_milk`): that segment’s **target EEF poses** and **gripper actions** become the waypoints. They come from the **source demo**, not from the PickPlace env.
- **Object-centric transform (e.g. “grasp milk” in a new scene):**  
  **`mimicgen/utils/pose_utils.py`**: **`transform_source_data_segment_using_object_pose(cur_object_pose, src_eef_poses, src_obj_pose)`**  
  - Converts source EEF poses to **relative to the source object** (e.g. milk in the demo).  
  - Re-applies those **relative** poses in the **current** scene using the **current** object pose (e.g. current milk).  
  So the “grasp milk” motion is: “do the same relative motion w.r.t. milk as in the demo,” which gives waypoints that move toward and around the current milk.
- **Execution:**  
  **`WaypointTrajectory.execute()`** in `waypoint.py`:  
  For each waypoint, it calls **`env_interface.target_pose_to_action(waypoint.pose)`** to get a **delta pose + gripper** action (OSC_POSE convention), optionally adds noise, then **`env.step(play_action)`**. So “grasp milk” is executed by replaying the transformed waypoint sequence; when the gripper closes and both fingerpads contact the milk, **`_check_grasp`** becomes True and the grasp subtask is considered complete.

### 5. Action ↔ pose (how a waypoint becomes an action)

In **`mimicgen/env_interfaces/robosuite.py`**:

- **`target_pose_to_action(target_pose)`** (used when executing waypoints):  
  - Current EEF pose from **`get_robot_eef_pose()`** (controller EEF site).  
  - Target position and rotation from `target_pose`.  
  - **Relative mode:** `delta_pos = (target_pos - curr_pos) / max_dpos` (clipped to [-1,1]); `delta_rot` as axis-angle from `target_rot @ curr_rot.T`, normalized by controller’s `output_max`.  
  - Returns 6-D normalized delta (3 pos + 3 rot); the script then appends gripper to get the full action for `env.step`.
- **`action_to_target_pose(action)`** is used when **parsing** demos to get target poses from recorded actions.

So “grasp milk” in code is: **source demo segment (EEF + gripper) → object-centric transform → waypoints → `target_pose_to_action` → `env.step`**; the env only detects grasp via **`_check_grasp`** (both fingerpads in contact with the object’s geoms) and updates rewards and subtask signals accordingly.

---

## How MimicGen uses grasp detection and the algorithm for smooth pick-and-place

MimicGen uses grasp (and place) detection in **two places**: when **recording** source demos and when **parsing** them into subtask segments. During **generation** it does not re-check grasp mid-segment; it replays a fixed, transformed waypoint sequence. Smoothness comes from **replaying human-like segments**, **object-centric warping**, and **interpolation + OSC tracking**.

### Where grasp detection is used

1. **Recording source demos**  
   When source demos are collected (e.g. human teleop), at every step the pipeline calls **`env_interface.get_datagen_info(action)`**, which includes **`get_subtask_term_signals()`**. That in turn uses the env’s **`_check_grasp`** and **`_check_success`** (object in bin) to fill binary signals like `grasp_milk`, `place_milk`, etc. Those time series are saved in the HDF5 under `datagen_info/subtask_term_signals/` (see **`prepare_src_dataset`** / **`file_utils.write_demo_to_hdf5`**). So the **recorded** grasp/place labels come directly from the same contact-based logic as in the env.

2. **Parsing source demos into subtask segments**  
   When loading the source dataset, **`parse_source_dataset`** in **`mimicgen/utils/file_utils.py`** uses these signals to **cut each trajectory into segments**:
   - For each subtask it has a **subtask_term_signal** (e.g. `grasp_milk`).
   - For that signal it takes the **first timestep where the value goes from 0 → 1** (using `diffs = indicators[1:] - indicators[:-1]` and the first nonzero index after the previous segment end).
   - That timestep is the **end** of the subtask; the segment is `[start, end]`.
   So the “grasp milk” segment is exactly the part of the demo from the end of the previous subtask up to (and including) the frame where the env first reported grasp. All EEF poses and gripper actions in that segment are the **waypoints** MimicGen will later reuse. Grasp detection is used only to **define segment boundaries**; it is not used again during execution of that segment.

3. **During generation (no mid-segment grasp check)**  
   When generating a new trajectory, for each subtask the code:
   - Picks a **source demo** (e.g. nearest-neighbor in object-centric space),
   - Takes that demo’s **precomputed segment** (already cut using the 0→1 transition above),
   - Transforms it object-centrically,
   - Builds a waypoint trajectory (with interpolation from current robot pose to the first waypoint),
   - **Executes every waypoint in order** via `target_pose_to_action` → `env.step(action)`.

   It does **not** stop early when `_check_grasp` becomes True during this execution. The segment length is fixed by the source demo; the fact that the source segment ended at grasp time is what makes the replayed motion “end” at a grasp. So grasp detection shapes **what segment we replay**, not **when we stop** during replay.

### The algorithm (end-to-end)

1. **Offline: record source demos**  
   Human (or script) plays the task. At each step: `env.step(action)`, then record states, actions, and **datagen_info** (including **subtask_term_signals** from `get_subtask_term_signals()` → `_check_grasp` / `_check_success`). Save to HDF5.

2. **Offline: parse segments**  
   For each demo, for each subtask signal (e.g. `grasp_milk`), find the **first 0→1** transition. Segment boundaries are `[prev_end, end_ind]`. Store per-demo **subtask indices** (N, S, 2) and **DatagenInfo** (eef_pose, target_pose, gripper_action, object_poses, subtask_term_signals).

3. **Offline: randomize segment boundaries (optional)**  
   **`randomize_subtask_boundaries()`**: For each subtask (except the last), add a random offset to the segment **end** index within `subtask_term_offset_range` (e.g. 10–20 steps). So the “grasp milk” segment might end a few steps before or after the exact 0→1 frame, adding diversity.

4. **Online: generate one trajectory**  
   - `env.reset()` (new object poses).
   - For each subtask in order:
     - **Select source segment:** e.g. **nearest_neighbor_object**: transform each source segment’s first EEF pose into the current object frame and pick the source demo that minimizes distance from current EEF to that transformed pose (**`selection_strategy.py`**).
     - **Get segment:** EEF poses, target poses, gripper actions for the chosen demo over that segment’s time range.
     - **Object-centric transform:** **`transform_source_data_segment_using_object_pose(current_object_pose, src_eef_poses, src_object_pose_at_segment_start)`** so the relative motion w.r.t. the object is preserved.
     - **Build waypoint trajectory:**  
       - Start from current EEF (or last segment’s last waypoint).  
       - **Merge** the transformed segment with **linear interpolation** from current pose to the first transformed waypoint (`num_interpolation_steps`, e.g. 5). So the arm smoothly moves from where it is to the start of “reach and grasp” in the new scene.  
       - Rotation is interpolated (e.g. axis-angle or slerp in **`pose_utils.interpolate_poses`** / **`interpolate_rotations`**).
     - **Execute:** For each waypoint, `action = target_pose_to_action(waypoint.pose)` (+ gripper, + optional noise), then `env.step(action)`. The **OSC_POSE** controller turns each delta pose into smooth joint motion; no per-waypoint “grasp check” is done.

5. **Why it looks smooth**  
   - **Content of the motion:** Segments are real human (or expert) motions that already look smooth and end at grasp/place.  
   - **Object-centric transfer:** The same relative approach and gripper timing w.r.t. the object is replayed in new object poses, so reach/grasp/place stay natural.  
   - **Smooth bridging:** Linear pose interpolation from current pose to the first waypoint of the segment avoids jumps.  
   - **Controller:** OSC_POSE tracks the target pose every step, so the robot smoothly follows the sequence of waypoints.  
   - **No reactive grasp logic:** MimicGen does not “detect grasp then close gripper” or “if not grasped, retry.” It commits to a fixed segment from the source; success depends on the object-centric assumption and the quality of the source demos.
