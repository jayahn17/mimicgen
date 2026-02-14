#!/usr/bin/env bash
# Test Pick and Place using the dataset MimicGen provides (download → prepare → generate → train → rollout video).
# Usage (from repo root, with conda activate mimicgen):
#   ./scripts/run_pick_place_train_show.sh
#   ./scripts/run_pick_place_train_show.sh --quick     # train 50 epochs only
#   ./scripts/run_pick_place_train_show.sh --skip-data # use existing /tmp pick_place data
#   ./scripts/run_pick_place_train_show.sh --no-open   # do not open video at end

set -e
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

QUICK=""
SKIP_DATA=""
NO_OPEN=""
for arg in "$@"; do
  case "$arg" in
    --quick)     QUICK=1 ;;
    --skip-data) SKIP_DATA=1 ;;
    --no-open)   NO_OPEN=1 ;;
  esac
done

echo "=== Pick and Place: MimicGen dataset → Train → Show output (repo: $REPO_ROOT) ==="
echo ""

# --- Step 1: Data (unless --skip-data) ---
if [ -z "$SKIP_DATA" ]; then
  echo "--- Step 1a: Download source (pick_place) ---"
  python -m mimicgen.scripts.download_datasets --dataset_type source --tasks pick_place

  echo ""
  echo "--- Step 1b: Prepare source dataset ---"
  python -m mimicgen.scripts.prepare_src_dataset \
    --dataset datasets/source/pick_place.hdf5 \
    --env_interface MG_PickPlace \
    --env_interface_type robosuite

  echo ""
  echo "--- Step 1c: Generate core configs ---"
  rm -rf /tmp/core_configs
  python -m mimicgen.scripts.generate_core_configs

  echo ""
  echo "--- Step 1d: Generate Pick and Place D0 dataset ---"
  python -m mimicgen.scripts.generate_dataset \
    --config /tmp/core_configs/demo_src_pick_place_task_D0.json \
    --auto-remove-exp
else
  echo "--- Step 1: Skipped (--skip-data). Expecting /tmp/core_datasets/pick_place/... ---"
  if [ ! -f "/tmp/core_datasets/pick_place/demo_src_pick_place_task_D0/demo.hdf5" ]; then
    echo "Missing /tmp/core_datasets/pick_place/demo_src_pick_place_task_D0/demo.hdf5. Run without --skip-data first."
    exit 1
  fi
fi

# --- Step 2: Training configs ---
echo ""
echo "--- Step 2: Generate training configs ---"
rm -rf /tmp/core_train_configs
python -m mimicgen.scripts.generate_core_training_configs

# Pick Pick and Place D0 low-dim config
TRAIN_CONFIG=""
for f in /tmp/core_train_configs/bc_rnn_low_dim_ds_pick_place_D0_seed_101.json \
         /tmp/core_train_configs/*pick_place*D0*seed*101*.json; do
  if [ -f "$f" ]; then
    TRAIN_CONFIG="$f"
    break
  fi
done
if [ -z "$TRAIN_CONFIG" ] || [ ! -f "$TRAIN_CONFIG" ]; then
  echo "No Pick and Place D0 training config found in /tmp/core_train_configs/"
  ls -la /tmp/core_train_configs/ 2>/dev/null || true
  exit 1
fi

if [ -n "$QUICK" ]; then
  QUICK_CONFIG="/tmp/core_train_configs/bc_rnn_low_dim_pick_place_D0_quick.json"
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
echo "--- Step 3: Train (robomimic BC-RNN on Pick and Place) ---"
python "$REPO_ROOT/third_party/robomimic/robomimic/scripts/train.py" --config "$TRAIN_CONFIG"

# --- Step 4: Find latest checkpoint ---
EXP_NAME="$(python -c "import json; print(json.load(open('$TRAIN_CONFIG'))['experiment']['name'])")"
OUT_BASE="/tmp/core_training_results/$EXP_NAME"
if [ ! -d "$OUT_BASE" ]; then
  echo "Training output dir not found: $OUT_BASE"
  exit 1
fi
LATEST_RUN="$(ls -1t "$OUT_BASE" 2>/dev/null | head -1)"
CKPT_DIR="$OUT_BASE/$LATEST_RUN/models"
if [ ! -d "$CKPT_DIR" ]; then
  echo "No models dir: $CKPT_DIR"
  exit 1
fi
BEST_CKPT="$(ls -1t "$CKPT_DIR"/*best*.pth 2>/dev/null | head -1)"
if [ -z "$BEST_CKPT" ]; then
  BEST_CKPT="$(ls -1t "$CKPT_DIR"/*.pth 2>/dev/null | head -1)"
fi
if [ -z "$BEST_CKPT" ] || [ ! -f "$BEST_CKPT" ]; then
  echo "No checkpoint found in $CKPT_DIR"
  exit 1
fi
echo "Using checkpoint: $BEST_CKPT"

# --- Step 5: Rollout and video (Pick and Place horizon 1000) ---
VIDEO_PATH="/tmp/mimicgen_pick_place_rollout.mp4"
echo ""
echo "--- Step 5: Run trained agent and save video ---"
python "$REPO_ROOT/third_party/robomimic/robomimic/scripts/run_trained_agent.py" \
  --agent "$BEST_CKPT" \
  --n_rollouts 3 \
  --horizon 1000 \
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
