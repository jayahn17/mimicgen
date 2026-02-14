#!/usr/bin/env bash
# Prepare all source datasets for data generation (Reproducing Experiments Step 1).
# Run after: python -m mimicgen.scripts.download_datasets --dataset_type source --tasks all
# Usage: from repo root, with mimicgen conda env active:
#   conda activate mimicgen
#   cd /path/to/mimicgen
#   ./scripts/run_prepare_all_src_datasets.sh

set -e
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"
SRC="datasets/source"

echo "=== Preparing all source datasets (repo root: $REPO_ROOT) ==="

for task in coffee coffee_preparation hammer_cleanup kitchen mug_cleanup nut_assembly pick_place square stack stack_three threading three_piece_assembly; do
  if [ ! -f "$SRC/${task}.hdf5" ]; then
    echo "Skip $task: $SRC/${task}.hdf5 not found (run: python -m mimicgen.scripts.download_datasets --dataset_type source --tasks all)"
    continue
  fi
  echo "--- Preparing $task ---"
  case $task in
    coffee)            interface=MG_Coffee ;;
    coffee_preparation) interface=MG_CoffeePreparation ;;
    hammer_cleanup)     interface=MG_HammerCleanup ;;
    kitchen)           interface=MG_Kitchen ;;
    mug_cleanup)       interface=MG_MugCleanup ;;
    nut_assembly)      interface=MG_NutAssembly ;;
    pick_place)        interface=MG_PickPlace ;;
    square)            interface=MG_Square ;;
    stack)             interface=MG_Stack ;;
    stack_three)       interface=MG_StackThree ;;
    threading)         interface=MG_Threading ;;
    three_piece_assembly) interface=MG_ThreePieceAssembly ;;
    *) echo "Unknown task $task"; exit 1 ;;
  esac
  python -m mimicgen.scripts.prepare_src_dataset \
    --dataset "$SRC/${task}.hdf5" \
    --env_interface "$interface" \
    --env_interface_type robosuite
done

echo "=== Done ==="
