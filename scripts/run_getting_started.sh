#!/usr/bin/env bash
# Run the Getting Started tutorial from start (https://mimicgen.github.io/docs/tutorials/getting_started.html)
# Usage: from repo root, with mimicgen conda env active:
#   conda activate mimicgen
#   cd /path/to/mimicgen
#   ./scripts/run_getting_started.sh

set -e
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "=== MimicGen Getting Started (from repo root) ==="
echo "Repo: $REPO_ROOT"
echo "Python: $(which python) ($(python --version))"
echo ""

(mimicgen) seongjaeahn@wifi-10-44-90-37 mimicgen % python3 mimicgen/scripts/download_datasets.py --dataset_type source --tasks square

/opt/homebrew/Cellar/python@3.13/3.13.3/Frameworks/Python.framework/Versions/3.13/Resources/Python.app/Contents/MacOS/Python: can't open file '/Users/seongjaeahn/mimicgen/mimicgen/mimicgen/scripts/download_datasets.py': [Errno 2] No such file or directory
(mimicgen) seongjaeahn@wifi-10-44-90-37 mimicgen % python3 mimicgen/scripts/download_datasets.py --dataset_type source --tasks square 
# Step 1: Prepare source human dataset (use -m so it works regardless of cwd)
echo "--- Step 1a: Download source demonstrations (square) ---"
python -m mimicgen.scripts.download_datasets --dataset_type source --tasks square

echo ""
echo "--- Step 1b: Add MimicGen annotations to source dataset ---"
python -m mimicgen.scripts.prepare_src_dataset \
  --dataset datasets/source/square.hdf5 \
  --env_interface MG_Square \
  --env_interface_type robosuite

# Step 2: Prepare data generation config (NUM_TRAJ=10, GUARANTEE=False already set in generate_core_configs.py)
echo ""
echo "--- Step 2: Generate core configs ---"
python -m mimicgen.scripts.generate_core_configs

# Step 3: Run data generation
echo ""
echo "--- Step 3: Run data generation (Square D1) ---"
python -m mimicgen.scripts.generate_dataset \
  --config /tmp/core_configs/demo_src_square_task_D1.json \
  --auto-remove-exp

echo ""
echo "=== Done. Output folder: /tmp/core_datasets/square/demo_src_square_task_D1 ==="
echo "  Check: demo.hdf5, important_stats.json, playback_*.mp4"
