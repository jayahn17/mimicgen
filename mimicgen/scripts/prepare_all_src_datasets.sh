#!/bin/bash
# Prepare all source datasets. Run from this directory (mimicgen/scripts/).
# From repo root, use: ./scripts/run_prepare_all_src_datasets.sh

set -e

# coffee
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/coffee.hdf5 \
    --env_interface MG_Coffee \
    --env_interface_type robosuite

# coffee_preparation
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/coffee_preparation.hdf5 \
    --env_interface MG_CoffeePreparation \
    --env_interface_type robosuite

# hammer_cleanup
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/hammer_cleanup.hdf5 \
    --env_interface MG_HammerCleanup \
    --env_interface_type robosuite

# kitchen
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/kitchen.hdf5 \
    --env_interface MG_Kitchen \
    --env_interface_type robosuite

# mug_cleanup
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/mug_cleanup.hdf5 \
    --env_interface MG_MugCleanup \
    --env_interface_type robosuite

# nut_assembly
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/nut_assembly.hdf5 \
    --env_interface MG_NutAssembly \
    --env_interface_type robosuite

# pick_place
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/pick_place.hdf5 \
    --env_interface MG_PickPlace \
    --env_interface_type robosuite

# square
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/square.hdf5 \
    --env_interface MG_Square \
    --env_interface_type robosuite

# stack
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/stack.hdf5 \
    --env_interface MG_Stack \
    --env_interface_type robosuite

# stack_three
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/stack_three.hdf5 \
    --env_interface MG_StackThree \
    --env_interface_type robosuite

# threading
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/threading.hdf5 \
    --env_interface MG_Threading \
    --env_interface_type robosuite

# three_piece_assembly
python -m mimicgen.scripts.prepare_src_dataset \
    --dataset ../../datasets/source/three_piece_assembly.hdf5 \
    --env_interface MG_ThreePieceAssembly \
    --env_interface_type robosuite
