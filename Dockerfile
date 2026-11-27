# Habitat-Sim 0.3.x (base di Habitat 3.0) + Habitat-Lab, rendering via Mesa (Intel/AMD/CPU).
# Ubuntu 22.04 + Python 3.9 sono la combinazione ufficialmente supportata dai pacchetti conda aihabitat.
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl wget git git-lfs unzip build-essential cmake \
        # --- OpenGL/EGL via Mesa (driver Intel iris/crocus, AMD radeonsi, llvmpipe software) ---
        libgl1 libglx-mesa0 libegl1 libgles2 libglvnd0 libgl1-mesa-dri libegl-mesa0 \
        libglu1-mesa mesa-utils mesa-vulkan-drivers libdrm2 \
        # --- X11 (finestra del viewer, anche via XWayland) ---
        libx11-6 libxext6 libxrender1 libxi6 libxrandr2 libxcursor1 libxinerama1 libxxf86vm1 \
        libxkbcommon-x11-0 x11-utils xauth x11-xserver-utils \
        libglib2.0-0 libsm6 libice6 \
        # utile per debug/video
        ffmpeg \
    && rm -rf /var/lib/apt/lists/*

# Utente non-root con UID/GID dell'host, cosi' i file in /work/data sono tuoi.
ARG UID=1000
ARG GID=1000
RUN groupadd -g ${GID} habitat 2>/dev/null || true \
 && useradd -m -u ${UID} -g ${GID} -s /bin/bash habitat \
 && mkdir -p /work && chown ${UID}:${GID} /work
USER habitat
ENV HOME=/home/habitat
WORKDIR /work

# Miniforge (conda-forge di default, solver veloce)
RUN curl -fsSL -o /tmp/miniforge.sh \
      https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh \
 && bash /tmp/miniforge.sh -b -p $HOME/conda && rm /tmp/miniforge.sh
ENV PATH=$HOME/conda/bin:$PATH

# habitat-sim con supporto Bullet (necessario per fisica / robot con braccio, es. Fetch/Spot)
ARG HABITAT_VERSION=0.3.3
RUN conda create -y -n habitat python=3.9 cmake=3.14.0 \
 && conda install -y -n habitat -c conda-forge -c aihabitat \
        habitat-sim=${HABITAT_VERSION} withbullet \
 && conda clean -afy
ENV PATH=$HOME/conda/envs/habitat/bin:$PATH \
    CONDA_DEFAULT_ENV=habitat

# habitat-lab (task, agenti, sensori RGBD, robot) + baselines, dallo stesso tag
RUN git clone --branch v${HABITAT_VERSION} --depth 1 https://github.com/facebookresearch/habitat-lab.git $HOME/habitat-lab \
 && cd $HOME/habitat-lab \
 && pip install --no-cache-dir -e habitat-lab \
 && pip install --no-cache-dir -e habitat-baselines

# Sorgenti di habitat-sim: servono solo per examples/viewer.py (il pacchetto conda non li include)
RUN git clone --branch v${HABITAT_VERSION} --depth 1 https://github.com/facebookresearch/habitat-sim.git $HOME/habitat-sim

# Immagine unica per tutte le GPU: libglvnd sceglie il driver a runtime.
#  - iGPU/AMD: Mesa (gia' installato) + /dev/dri  -> docker-compose.dri.yml
#  - NVIDIA:   librerie GL/EGL iniettate dal NVIDIA Container Toolkit -> docker-compose.nvidia.yml
#  - niente GPU: Mesa llvmpipe (CPU)
# Non forzare qui il vendor GL (es. __GLX_VENDOR_LIBRARY_NAME), altrimenti NVIDIA non verrebbe usata.
ENV PYTHONUNBUFFERED=1

COPY --chown=habitat:habitat scripts/ /work/scripts/
CMD ["bash"]
