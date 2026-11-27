#!/usr/bin/env bash
# Wrapper portabile: prepara auth X11, rileva /dev/dri, lancia il servizio.
#   ./run.sh build            -> build immagine
#   ./run.sh                  -> shell interattiva nel container
#   ./run.sh test_scene       -> scarica le scene di test se mancano e le apre nel viewer di habitat-sim
#   ./run.sh apartment_scene  -> apre l'appartamento ReplicaCAD apt_1 nel viewer di habitat-sim
#   ./run.sh <cmd...>         -> esegue un comando nel container
set -euo pipefail
cd "$(dirname "$0")"

export HOST_UID=$(id -u) HOST_GID=$(id -g)
export DISPLAY="${DISPLAY:-:0}"

# Cookie X11 in un file dedicato (family wildcard => valido in qualsiasi container/host, X11 o XWayland)
export XAUTH_FILE="${XAUTH_FILE:-/tmp/.docker.xauth}"
if command -v xauth >/dev/null 2>&1; then
  rm -f "$XAUTH_FILE"; touch "$XAUTH_FILE"; chmod 644 "$XAUTH_FILE"
  xauth nlist "$DISPLAY" 2>/dev/null | sed -e 's/^..../ffff/' | xauth -f "$XAUTH_FILE" nmerge - 2>/dev/null || true
else
  echo "ATTENZIONE: 'xauth' non trovato sull'host (apt install xauth); la finestra potrebbe non aprirsi." >&2
  touch "$XAUTH_FILE"
fi

# Scelta GPU: GPU=nvidia|dri|software per forzare, altrimenti autodetect.
GPU="${GPU:-auto}"
if [ "$GPU" = auto ]; then
  if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1 \
     && docker info 2>/dev/null | grep -qi 'runtimes:.*nvidia'; then
    GPU=nvidia
  elif [ -d /dev/dri ]; then
    GPU=dri
  else
    GPU=software
  fi
fi

FILES=(-f docker-compose.yml)
case "$GPU" in
  nvidia)   FILES+=(-f docker-compose.nvidia.yml) ;;
  dri)      FILES+=(-f docker-compose.dri.yml)
            export VIDEO_GID=$(getent group video  | cut -d: -f3 || echo 44)
            export RENDER_GID=$(getent group render | cut -d: -f3 || echo 992) ;;
  software) echo "Nessuna GPU rilevata: rendering software (llvmpipe), piu' lento." >&2 ;;
  *) echo "GPU='$GPU' non valido (nvidia|dri|software|auto)" >&2; exit 1 ;;
esac
echo ">> Modalita' GPU: $GPU" >&2

mkdir -p data workspace
dc() { docker compose "${FILES[@]}" "$@"; }

case "${1:-shell}" in
  build)  shift; dc build "$@" ;;
  shell)  dc run --rm habitat bash ;;
  test_scene) shift; dc run --rm habitat bash scripts/test_scene.sh "$@" ;;
  apartment_scene) shift; dc run --rm habitat bash scripts/apartment_scene.sh "$@" ;;
  *)      dc run --rm habitat "$@" ;;
esac
