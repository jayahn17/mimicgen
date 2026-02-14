#!/usr/bin/env bash
# Run from repo root with: conda activate mimicgen && ./scripts/install_in_conda_env.sh
# Installs third_party deps and mimicgen in the active conda env.

set -e
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "Repo root: $REPO_ROOT"
echo "Python: $(which python) ($(python --version))"
echo ""

echo "Installing robomimic from third_party (use env's pip: python -m pip)..."
python -m pip install -e third_party/robomimic

echo "Installing robosuite deps (mujoco, numba, scipy, etc.)..."
python -m pip install "numpy>=1.13.3" "numba>=0.49.1" "scipy>=1.2.3" "mujoco>=2.3.0" Pillow opencv-python termcolor

echo "Installing robosuite from third_party (--no-deps; pynput needs Python 3.9+ on macOS)..."
python -m pip install --no-deps -e third_party/robosuite

echo "Installing mimicgen in editable mode..."
python -m pip install -e .

echo "Installing robosuite_task_zoo (Kitchen/Hammer tasks; install_requires already empty in third_party)..."
python -m pip install -e third_party/robosuite-task-zoo

echo ""
echo "Optional: pygame (for annotate_subtasks)"
echo "  python -m pip install pygame"
echo ""
echo "Test (from repo root): python -m mimicgen.scripts.demo_random_action"
