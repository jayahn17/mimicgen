#!/usr/bin/env bash
# End-to-end: demos → train → rollout video → open video
# Usage (from repo root, with conda activate mimicgen):
#   ./scripts/run_demos_train_show.sh
#   ./scripts/run_demos_train_show.sh --quick          # train 50 epochs only
#   ./scripts/run_demos_train_show.sh --skip-data      # use existing /tmp generated data
#   ./scripts/run_demos_train_show.sh --human-only     # use existing human dataset (no download, no MimicGen generation)
#   ./scripts/run_demos_train_show.sh --no-open        # do not open video at end
#
# For --human-only, use SOURCE_DATASET to point to your HDF5 (default: datasets/source/square.hdf5).

set -e
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# Default path to existing human (source) dataset; override with env SOURCE_DATASET
SOURCE_DATASET="${SOURCE_DATASET:-$REPO_ROOT/datasets/source/square.hdf5}"

QUICK=""
SKIP_DATA=""
HUMAN_ONLY=""
NO_OPEN=""
for arg in "$@"; do
  case "$arg" in
    --quick)      QUICK=1 ;;
    --skip-data)  SKIP_DATA=1 ;;
    --human-only) HUMAN_ONLY=1 ;;
    --no-open)    NO_OPEN=1 ;;
  esac
done

echo "=== Demos → Train → Show output (repo: $REPO_ROOT) ==="
echo ""

# --- Step 1: Data ---
if [ -n "$HUMAN_ONLY" ]; then
  echo "--- Mode: human-only (use existing source dataset, no download, no MimicGen generation) ---"
  if [ ! -f "$SOURCE_DATASET" ]; then
    echo "Source dataset not found: $SOURCE_DATASET"
    echo "Set SOURCE_DATASET=/path/to/your/source.hdf5 or run download first (without --human-only)."
    exit 1
  fi
  PREPARED_SOURCE="/tmp/square_prepared_from_human.hdf5"
  echo "--- Step 1: Prepare source dataset (write to $PREPARED_SOURCE) ---"
  python -m mimicgen.scripts.prepare_src_dataset \
    --dataset "$SOURCE_DATASET" \
    --env_interface MG_Square \
    --env_interface_type robosuite \
    --output "$PREPARED_SOURCE"

  echo ""
  echo "--- Step 2: Write training config for human dataset ---"
  mkdir -p /tmp/core_train_configs
  python -m mimicgen.scripts.write_human_training_config \
    --dataset "$PREPARED_SOURCE" \
    --output /tmp/core_train_configs/bc_rnn_low_dim_human_square_seed_101.json
  TRAIN_CONFIG="/tmp/core_train_configs/bc_rnn_low_dim_human_square_seed_101.json"
elif [ -z "$SKIP_DATA" ]; then
  echo "--- Step 1a: Download source (square) ---"
  python -m mimicgen.scripts.download_datasets --dataset_type source --tasks square

  echo ""
  echo "--- Step 1b: Prepare source dataset ---"
  python -m mimicgen.scripts.prepare_src_dataset \
    --dataset datasets/source/square.hdf5 \
    --env_interface MG_Square \
    --env_interface_type robosuite

  echo ""
  echo "--- Step 1c: Generate core configs ---"
  python -m mimicgen.scripts.generate_core_configs

  echo ""
  echo "--- Step 1d: Generate Square D1 dataset ---"
  python -m mimicgen.scripts.generate_dataset \
    --config /tmp/core_configs/demo_src_square_task_D1.json \
    --auto-remove-exp

  echo ""
  echo "--- Step 2: Generate training configs ---"
  rm -rf /tmp/core_train_configs
  python -m mimicgen.scripts.generate_core_training_configs

  # Pick Square D1 low-dim config (generated json)
  TRAIN_CONFIG=""
  for f in /tmp/core_train_configs/bc_rnn_low_dim_ds_square_D1_seed_101.json \
           /tmp/core_train_configs/*square_D1*seed*101*.json; do
    if [ -f "$f" ]; then
      TRAIN_CONFIG="$f"
      break
    fi
  done
  if [ -z "$TRAIN_CONFIG" ] || [ ! -f "$TRAIN_CONFIG" ]; then
    echo "No Square D1 training config found in /tmp/core_train_configs/"
    ls -la /tmp/core_train_configs/ 2>/dev/null || true
    exit 1
  fi
else
  echo "--- Step 1: Skipped (--skip-data). Expecting /tmp/core_datasets/square/... ---"
  if [ ! -f "/tmp/core_datasets/square/demo_src_square_task_D1/demo.hdf5" ]; then
    echo "Missing /tmp/core_datasets/square/demo_src_square_task_D1/demo.hdf5. Run without --skip-data first."
    exit 1
  fi
  echo ""
  echo "--- Step 2: Generate training configs ---"
  rm -rf /tmp/core_train_configs
  python -m mimicgen.scripts.generate_core_training_configs
  TRAIN_CONFIG=""
  for f in /tmp/core_train_configs/bc_rnn_low_dim_ds_square_D1_seed_101.json \
           /tmp/core_train_configs/*square_D1*seed*101*.json; do
    if [ -f "$f" ]; then
      TRAIN_CONFIG="$f"
      break
    fi
  done
  if [ -z "$TRAIN_CONFIG" ] || [ ! -f "$TRAIN_CONFIG" ]; then
    echo "No Square D1 training config found in /tmp/core_train_configs/"
    exit 1
  fi
fi

if [ -n "$QUICK" ]; then
  QUICK_CONFIG="/tmp/core_train_configs/bc_rnn_low_dim_square_D1_quick.json"
  python -c "
import json
with open('$TRAIN_CONFIG') as f:
    c = json.load(f)
c['train']['num_epochs'] = 50
with open('$QUICK_CONFIG', 'w') as f:
    json.dump(c, f, indent=4)
"
  TRAIN_CONFIG="$QUICK_CONFIG"
  echo "Quick run: using 50 epochs ($TRAIN_CONFIG)"
fi

# --- Step 3: Train ---
echo ""
echo "--- Step 3: Train (robomimic BC-RNN) ---"
python "$REPO_ROOT/third_party/robomimic/robomimic/scripts/train.py" --config "$TRAIN_CONFIG"

# --- Step 4: Find latest checkpoint ---
EXP_NAME="$(python -c "import json; print(json.load(open('$TRAIN_CONFIG'))['experiment']['name'])")"
OUT_BASE="/tmp/core_training_results/$EXP_NAME"
if [ ! -d "$OUT_BASE" ]; then
  echo "Training output dir not found: $OUT_BASE"
  exit 1
fi
# Latest timestamped run
LATEST_RUN="$(ls -1t "$OUT_BASE" 2>/dev/null | head -1)"
CKPT_DIR="$OUT_BASE/$LATEST_RUN/models"
if [ ! -d "$CKPT_DIR" ]; then
  echo "No models dir: $CKPT_DIR"
  exit 1
fi
# Prefer best-success checkpoint, else latest .pth
BEST_CKPT="$(ls -1t "$CKPT_DIR"/*best*.pth 2>/dev/null | head -1)"
if [ -z "$BEST_CKPT" ]; then
  BEST_CKPT="$(ls -1t "$CKPT_DIR"/*.pth 2>/dev/null | head -1)"
fi
if [ -z "$BEST_CKPT" ] || [ ! -f "$BEST_CKPT" ]; then
  echo "No checkpoint found in $CKPT_DIR"
  exit 1
fi
echo "Using checkpoint: $BEST_CKPT"

# --- Step 5: Rollout and video ---
VIDEO_PATH="/tmp/mimicgen_trained_rollout.mp4"
echo ""
echo "--- Step 5: Run trained agent and save video ---"
python "$REPO_ROOT/third_party/robomimic/robomimic/scripts/run_trained_agent.py" \
  --agent "$BEST_CKPT" \
  --n_rollouts 3 \
  --horizon 400 \
  --video_path "$VIDEO_PATH" \
  --video_skip 5 \
  --camera_names agentview \
  --seed 0

echo ""
echo "=== Done. Video: $VIDEO_PATH ==="
if [ -z "$NO_OPEN" ] && [ -f "$VIDEO_PATH" ]; then
  if [ "$(uname)" = "Darwin" ]; then
    open "$VIDEO_PATH"
  elif [ -n "$(which xdg-open 2>/dev/null)" ]; then
    xdg-open "$VIDEO_PATH"
  else
    echo "Open the video manually: $VIDEO_PATH"
  fi
fi
