#!/usr/bin/env bash
# Scarica (se mancano) le scene di test e apre il viewer interattivo di habitat-sim.
set -euo pipefail
cd /work
if [ ! -d data/scene_datasets/habitat-test-scenes ]; then
  python -m habitat_sim.utils.datasets_download --uids habitat_test_scenes --data-path data/ --no-prune
fi
if [ ! -d data/objects/example_objects ]; then
  python -m habitat_sim.utils.datasets_download --uids habitat_example_objects --data-path data/ --no-prune
fi
echo "--- Renderer:"; glxinfo -B 2>/dev/null | grep -E "renderer string|OpenGL version" || true
cd $HOME/habitat-sim
exec python examples/viewer.py --scene /work/data/scene_datasets/habitat-test-scenes/skokloster-castle.glb "$@"
