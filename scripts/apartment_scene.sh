#!/usr/bin/env bash
# Apre un appartamento ReplicaCAD (mobili e oggetti separati) nel viewer di habitat-sim.
#   ./run.sh apartment_scene            -> apt_1
#   ./run.sh apartment_scene apt_3      -> un altro appartamento (apt_0 ... apt_5), se presente su disco
# Se il dataset manca, lo scarica intero (tutte le scene).
# Altri argomenti vengono passati al viewer (es. --use-default-lighting).
set -euo pipefail
SCENE="${1:-apt_1}"
[ $# -gt 0 ] && shift

if [ ! -d /work/data/replica_cad ]; then
  python -m habitat_sim.utils.datasets_download --uids replica_cad_dataset --data-path /work/data
fi

echo "--- Renderer:"; glxinfo -B 2>/dev/null | grep -E "renderer string|OpenGL version" || true
cd "$HOME/habitat-sim"
exec python examples/viewer.py \
  --dataset /work/data/replica_cad/replicaCAD.scene_dataset_config.json \
  --scene "$SCENE" "$@"
