#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/asic
image=openroad/orfs@sha256:9fa4d27056b8f82443b7d0e9d98ce34d48ce67797394f7b06f7fe4b0bd266191
docker run --rm -v "$PWD/rtl:/lab/rtl:ro" -v "$PWD/asic:/lab/asic:ro" \
  -v "$PWD/build/asic:/out" -w /OpenROAD-flow-scripts/flow \
  -e QT_QPA_PLATFORM=offscreen "$image" \
  bash -ec 'source ../env.sh
    make DESIGN_CONFIG=/lab/asic/config.mk WORK_HOME=/out NUM_CORES=2 finish
    make DESIGN_CONFIG=/lab/asic/config.mk WORK_HOME=/out NUM_CORES=2 drc'
test -s build/asic/results/nangate45/checksum_tree/base/6_final.gds
python3 asic/check.py build/asic
