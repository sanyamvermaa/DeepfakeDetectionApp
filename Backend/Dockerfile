# syntax=docker/dockerfile:1
#
# DeepFake Detection System — backend image.
#
# Build context is Backend/ (see docker-compose.yml). Build from the repo root:
#     docker build -t deepfake-backend ./Backend
#
# Model weights are deliberately NOT baked in — they are ~3 GB and live on
# Google Drive. Mount Backend/weight/ at /app/weight at run time:
#     docker run --rm --gpus all -p 7860:7860 \
#         -v "$(pwd)/Backend/weight:/app/weight:ro" \
#         --env-file .env deepfake-backend
#
# The base image is linux/amd64 only. On Apple Silicon or another arm64 host,
# add --platform linux/amd64; it will run under emulation, slowly, and without
# GPU access. See docker-compose.yml for the CPU-only notes.

# CUDA 12.1 + cuDNN 9 runtime, matching the torch 2.5.1+cu121 / torchvision
# 0.20.1+cu121 pins in Backend/requirements.txt. torch is already installed in
# this image, which is why it is filtered out of the pip install below.
FROM pytorch/pytorch:2.5.1-cuda12.1-cudnn9-runtime

LABEL org.opencontainers.image.title="DeepFake Detection Backend" \
      org.opencontainers.image.description="FastAPI backend: GenConViT video + Wav2Vec2 audio deepfake detection" \
      org.opencontainers.image.source="https://github.com/sanyamvermaa/DeepfakeDetectionApp" \
      org.opencontainers.image.licenses="Apache-2.0"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    # Keep the HuggingFace cache on a known path so it can be volume-mounted
    # and the ~360 MB Wav2Vec2 download survives container restarts.
    HF_HOME=/app/.cache/huggingface

# ─── System packages ─────────────────────────────────────────────────────────
#   build-essential + cmake : dlib compiles from source (face_recognition needs it)
#   ffmpeg                  : audio extraction (moviepy/librosa) and yt-dlp stream merging
#   libgl1 + libglib2.0-0   : OpenCV's runtime shared-library dependencies
#   curl                    : HEALTHCHECK
RUN apt-get update && apt-get install --no-install-recommends -y \
        build-essential \
        cmake \
        ffmpeg \
        libgl1 \
        libglib2.0-0 \
        curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# ─── Python dependencies ─────────────────────────────────────────────────────
COPY requirements.txt /tmp/requirements.txt

# The base image already ships torch 2.5.1+cu121, torchvision 0.20.1+cu121,
# triton and the NVIDIA CUDA runtime wheels. Reinstalling them from PyPI fails
# (the +cu121 local version is not on PyPI) and would waste ~2.5 GB, so they
# are filtered out and the rest of the pinned set is installed on top.
RUN grep -vE '^(torch|torchvision|triton|nvidia-|cuda-)' /tmp/requirements.txt \
        > /tmp/requirements.docker.txt \
    && pip install --no-cache-dir -r /tmp/requirements.docker.txt \
    && rm -f /tmp/requirements.txt /tmp/requirements.docker.txt

# dlib and face_recognition are not pip-pinned in requirements.txt (see the
# header note there — conda is the easy route). In the image we build dlib
# from source, which is what build-essential and cmake are for. This is the
# slowest layer of the build by a wide margin.
RUN pip install --no-cache-dir dlib==20.0.1 face_recognition==1.3.0

# ─── Application code ────────────────────────────────────────────────────────
# Copied after the dependency layers so code edits do not invalidate them.
COPY . /app

# Remove anything that should never be in the image even if .dockerignore was
# bypassed: weights are mounted, and the runtime data files belong to the host.
RUN rm -rf /app/weight /app/verified /app/feedback_data.jsonl \
           /app/Dockerfile /app/.dockerignore /app/generate_dummy_weights.py \
    && mkdir -p /app/weight /app/verified/real /app/verified/fake /app/.cache/huggingface

# ─── Run as a non-root user ──────────────────────────────────────────────────
RUN useradd --create-home --uid 1000 appuser \
    && chown -R appuser:appuser /app
USER appuser

EXPOSE 7860

# models_loaded only flips true once the ~3 GB of weights are in memory, so the
# start period is generous. A failing healthcheck almost always means the
# weights volume is empty.
HEALTHCHECK --interval=30s --timeout=10s --start-period=300s --retries=3 \
    CMD curl -fsS http://localhost:7860/health || exit 1

# --workers 1 is mandatory: the GPU model is shared behind a threading.Lock and
# is not multiprocess-safe. Do not raise it.
CMD ["uvicorn", "server:app", "--host", "0.0.0.0", "--port", "7860", "--workers", "1"]
