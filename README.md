# 🛡️ DeepFake Detection System

> Real-time multimodal deepfake detection using GenConViT video analysis, Wav2Vec2 audio analysis, and a Reinforcement Learning fusion layer — served over FastAPI with WebSocket streaming to an Android client.

---

## 📌 Table of Contents
- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Supported Platforms](#supported-platforms)
- [Project Structure](#project-structure)
- [Quick Start](#quick-start)
- [API Reference](#api-reference)
- [Configuration](#configuration)
- [Demo](#demo)
- [Docs](#docs)
- [FAQ / Common Issues](#faq--common-issues)
- [Maintainers](#maintainers)
- [License](#license)

---

## Overview

This system detects AI-generated (deepfake) video and audio content in near real-time. It combines:

- **GenConViT** (Generative Convolutional Vision Transformer) for per-frame video analysis
- **Wav2Vec2** (HuggingFace) for audio deepfake detection
- A **Security-First Fusion** strategy that detects face-swap and voice-clone attack patterns
- An **RL-based adaptive weight** system that learns from user feedback
- A **Gemini LLM watermark detector** (optional) that identifies AI-generation watermarks

The backend exposes a **FastAPI** REST + WebSocket server. The Android frontend streams live screen frames and microphone audio to the backend, receives real-time predictions, and displays verdicts with confidence scores in a floating overlay.

---

## Features

| Feature | Description |
|---|---|
| 🎥 Real-time video analysis | WebSocket streaming from Android → 15-frame batch inference per cycle |
| 🎙️ Audio deepfake detection | Wav2Vec2 model analyzes captured audio alongside video |
| 🔐 Security-first fusion | Detects mismatch attacks (face-swap + real audio, or voice-clone + real video) |
| 🤖 RL adaptive fusion | Learns optimal video/audio weight ratios from user feedback |
| 🖼️ Watermark detection | Gemini LLM checks frames for AI generation watermarks (Veo etc.) |
| 📁 File upload analysis | Upload image or video files for offline analysis |
| 🔗 URL analysis | Paste a YouTube or Instagram link — the server downloads it with `yt-dlp` and analyses it as an async job with progress polling |
| ⏱️ ETA countdown | Long-running analyses report a live progress estimate back to the client |
| 📊 Feedback loop | Users can flag wrong predictions; system re-weights fusion accordingly |

---

## Tech Stack

### Backend
| Component | Technology |
|---|---|
| Web framework | FastAPI + Uvicorn |
| Video model | GenConViT (ED + VAE heads) via CVIT detector |
| Audio model | `garystafford/wav2vec2-deepfake-voice-detector` (HuggingFace Transformers) |
| Face detection | `face-recognition` + dlib |
| Image processing | OpenCV, Pillow |
| Audio processing | librosa, moviepy |
| URL download | yt-dlp (+ ffmpeg for stream merging) |
| Optional LLM | Google Gemini API (`google-genai`) |
| RL system | Pure-Python gradient descent (no RL libraries) |
| Runtime | Python 3.10, Conda (`deepfake` env) |

### Frontend
| Component | Technology |
|---|---|
| Platform | Android (Kotlin), API 27+ |
| Screen capture | MediaProjection |
| Networking | OkHttp WebSocket |
| Audio | MediaProjection audio / AudioRecord |
| Build | Gradle 8.5, JDK 17 or 21 |

---

## Supported Platforms

| OS | Status | Notes |
|---|---|---|
| **Linux (x86_64 + NVIDIA GPU)** | ✅ **Tested** | The only configuration the project has actually run on. `Backend/environment.yml` pins Linux + CUDA 12.1 builds. |
| **Linux (CPU only)** | ⚠️ Works, slow | ~10× slower inference. Fine for API testing, too slow for the real-time overlay. |
| **macOS** | ⚠️ Best effort | `environment.yml` will not resolve (Linux + CUDA pins). Use Docker, or build an env by hand from `Backend/requirements.txt` with the CPU torch build. No GPU acceleration. |
| **Windows** | ⚠️ Best effort — use Docker | Same resolution problem, plus dlib needs Visual Studio Build Tools. **Docker is the supported Windows route.** `scripts/setup.ps1` exists but may not complete. |

GPU is strongly recommended: 4 GB+ VRAM, 8 GB+ RAM, 5 GB+ free disk (the model weights alone are ~3 GB).

---

## Project Structure

```
DeepfakeDetectionApp/
├── Backend/
│   ├── server.py              # FastAPI app — REST + WebSocket endpoints
│   ├── detector.py            # Main orchestrator (DeepFakeDetector class)
│   ├── config.py              # Central configuration (loads .env)
│   ├── requirements.txt       # Python dependencies (pip)
│   ├── environment.yml        # Full pinned conda environment (Linux + CUDA 12.1)
│   ├── Dockerfile             # Backend container image
│   ├── feedback_data.jsonl    # Persistent user feedback store (gitignored)
│   ├── rl_weights.json        # Saved RL fusion weights
│   ├── detectors/
│   │   ├── base_detector.py       # DetectionResult dataclass
│   │   ├── cvit_detector.py       # GenConViT video detector
│   │   ├── audio_detector.py      # Wav2Vec2 audio detector
│   │   ├── video_detector.py      # High-level video pipeline
│   │   ├── gemini_detector.py     # Gemini API detector (optional)
│   │   ├── watermark_detector.py  # LLM watermark check
│   │   ├── fusion_strategy.py     # SecurityFirst / Weighted / Max / Adaptive strategies
│   │   └── rl_system.py           # RL adaptive fusion + feedback database
│   ├── utils/
│   │   ├── video_processor.py     # Frame extraction utilities
│   │   ├── audio_processor.py     # Audio extraction utilities
│   │   └── url_downloader.py      # yt-dlp download + host validation
│   ├── model/                 # GenConViT model definition files
│   └── weight/                # ⬅ MODEL WEIGHTS GO HERE (gitignored, ~3 GB)
│
├── CVIT_DF/                   # Standalone GenConViT evaluation harness — see below
│
├── frontend/                  # Android app (DeepGuard) — see frontend/README.md
│   └── app/android/
│
├── docs/                      # Project documentation — see Docs section
├── scripts/
│   ├── setup.sh               # One-shot setup (Linux/macOS)
│   └── setup.ps1              # One-shot setup (Windows, best effort)
│
├── docker-compose.yml         # GPU stack
├── docker-compose.cpu.yml     # CPU-only override
├── .env.example               # Copy to .env
├── README.md
├── HANDOVER_CHECKLIST.md
├── CHANGELOG.md
├── LICENSE
└── THIRD_PARTY_NOTICES.md
```

### What is `CVIT_DF/`?

`CVIT_DF/` is a **standalone evaluation harness for the GenConViT model**, kept
separate from the live backend. It is the upstream GenConViT inference code
(`inference.py`, `prediction.py`, `model/`, `dataset/loader.py`) plus sample
video, and it runs the video model directly on files from the command line —
no FastAPI, no audio, no fusion, no Android.

Use it to sanity-check the video model in isolation, for example after changing
weights:

```bash
conda activate deepfake
cd CVIT_DF
python prediction.py --p test_videos --net genconvit
```

Two things to know:

- `CVIT_DF/model/` **partially duplicates** `Backend/model/`. They have drifted;
  the backend's copy is the one that serves predictions. Treat `Backend/model/`
  as authoritative and `CVIT_DF/model/` as the reference implementation.
- Its sample video (`test_videos/`, `input_video/`) is **no longer in git** as of
  v1.1.0. See [docs/data/MEDIA.md](docs/data/MEDIA.md).

---

## Quick Start

### Prerequisites
- Conda (Miniconda / Anaconda) — or Docker, see Option B
- Python 3.10 (exactly — `timm 0.6.5` and `torch 2.5.1` are pinned against it)
- CUDA-capable NVIDIA GPU recommended; CPU works but is ~10× slower

### Clone

```bash
git clone https://github.com/sanyamvermaa/DeepfakeDetectionApp.git
cd DeepfakeDetectionApp
```

---

### Option A — Setup script (recommended)

```bash
./scripts/setup.sh
```

One command from a fresh clone. It checks for conda (falling back to
`python3.10` + pip), creates or updates the `deepfake` environment, copies
`.env.example` to `.env`, downloads the ~3 GB of model weights into
`Backend/weight/` with `gdown` (skipping anything already there), and prints the
commands to start and test the server. It stops at the first real error.

Verify an existing install without changing anything:

```bash
./scripts/setup.sh --check
```

On Windows: `.\scripts\setup.ps1` (best effort — see
[Supported Platforms](#supported-platforms); Docker is the supported route).

---

### Option B — Docker

Needs the model weights on the host first (`./scripts/setup.sh --check`
confirms they are in place, or download them manually — see
[Model weights](#model-weights)).

```bash
cp .env.example .env
docker compose up --build
```

GPU access requires the
[NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/).
Weights are mounted read-only from `Backend/weight/` and are never baked into
the image.

**CPU only** — drops the NVIDIA device reservation so compose starts on a
machine with no GPU:

```bash
docker compose -f docker-compose.yml -f docker-compose.cpu.yml up --build
```

Expect ~30–60 s per analysis cycle instead of a few seconds. Good enough for
`/health`, `/analyze_file` and exploring the API; too slow for the Android
app's real-time overlay. Nothing else needs changing — the CUDA build of torch
falls back to CPU on its own when no GPU is visible.

> The base image `pytorch/pytorch:2.5.1-cuda12.1-cudnn9-runtime` is
> **linux/amd64 only**. On Apple Silicon add `--platform linux/amd64` to build
> under emulation (slow, no GPU).

---

### Option C — Manual setup

```bash
# 1. Create the environment
conda env create -f Backend/environment.yml
conda activate deepfake

#    …or, without conda (CPU / non-Linux — expect to fight dlib):
#    python3.10 -m venv .venv && source .venv/bin/activate
#    pip install -r Backend/requirements.txt

# 2. Configure
cp .env.example .env
#    Edit .env only if you want Gemini watermark detection:
#      GEMINI_API_KEY=your-key-here
#      USE_GEMINI=true

# 3. Download the model weights (see below)

# 4. Run
cd Backend
python server.py
```

---

### Model weights

Both GenConViT weight files go in **`Backend/weight/`** — this is the only
location the code reads (`Backend/detectors/cvit_detector.py`):

```
Backend/weight/
├── genconvit_ed_inference.pth     (~227 MB)
└── genconvit_vae_inference.pth    (~2.6 GB)
```

📦 **[Download from Google Drive](https://drive.google.com/drive/folders/1p3KVR46Gfp_3KVOChD4teS8buLBxTGRy)**

`./scripts/setup.sh` downloads them for you with `gdown`. The filenames (without
`.pth`) are configurable via `CVIT_ED_WEIGHT` / `CVIT_VAE_WEIGHT` in
`Backend/config.py`.

> ⚠️ The Drive folder currently sits on a personal account and needs moving to a
> department-owned one — see `HANDOVER_CHECKLIST.md` item 15.1.5.

---

### Run the server

```bash
conda activate deepfake
cd Backend
python server.py
# or
uvicorn server:app --host 0.0.0.0 --port 7860 --workers 1
```

> Always `--workers 1`. The GPU model is shared behind a `threading.Lock` and is
> not multiprocess-safe.

First start downloads the Wav2Vec2 audio model from HuggingFace (~360 MB) and
loads ~3 GB of weights, so give it a minute.

Server available at:
- REST API: `http://localhost:7860`
- WebSocket: `ws://localhost:7860/ws/analyze`
- Docs: `http://localhost:7860/docs`

### Test it

```bash
curl http://localhost:7860/health
# {"status":"ok","models_loaded":true,...}
```

---

## API Reference

| Endpoint | Method | Description |
|---|---|---|
| `/` | GET | Server status |
| `/health` | GET | Health check |
| `/ws/analyze` | WebSocket | Real-time streaming analysis |
| `/predict` | POST | Single frame + audio (legacy) |
| `/predict_batch` | POST | Batch frames + audio (primary Android endpoint) |
| `/analyze_file` | POST | Upload image or video file |
| `/analyze_url` | POST | Start analysis of a YouTube/Instagram URL. Returns `{job_id, status}` immediately |
| `/analyze_url_status/{job_id}` | GET | Poll a `/analyze_url` job: `queued` → `downloading` → `analyzing` → `done` (or `error`) |
| `/check_person` | POST | Lightweight face presence check |
| `/feedback` | POST | Submit user feedback for RL learning |
| `/verify` | POST | Save user-verified media to dataset |
| `/stats` | GET | Server statistics + RL weights |

Full interactive docs at `/docs` (Swagger UI) when the server is running.

### URL analysis

`/analyze_url` is asynchronous because downloading plus analysing a video takes
far longer than an HTTP request should: POST the URL, get a `job_id`, then poll
`/analyze_url_status/{job_id}` until it reports `done`.

```bash
JOB=$(curl -s -X POST http://localhost:7860/analyze_url \
       -H 'Content-Type: application/json' \
       -d '{"url":"https://www.youtube.com/watch?v=..."}' | jq -r .job_id)

curl -s "http://localhost:7860/analyze_url_status/$JOB"
```

Guard rails, all in `Backend/config.py`: only YouTube and Instagram hosts are
accepted (`ALLOWED_URL_HOSTS`), videos over 10 minutes
(`MAX_URL_VIDEO_DURATION_SEC`) or 200 MB (`MAX_URL_VIDEO_FILESIZE_MB`) are
rejected, the download times out after 120 s
(`URL_DOWNLOAD_TIMEOUT_SEC`), and finished jobs stay queryable for 30 minutes
(`JOB_RESULT_TTL_SEC`). Requires `ffmpeg` on PATH for stream merging.

---

## Configuration

Secrets and per-machine settings live in `.env` at the repo root (copy from
`.env.example`); `Backend/config.py` loads it automatically with `python-dotenv`.
Real environment variables override the file.

| Variable | Default | Description |
|---|---|---|
| `GEMINI_API_KEY` | `""` | Google AI Studio key. Blank disables watermark detection |
| `USE_GEMINI` | `false` | Enable the Gemini watermark detector. Must be false when the key is blank |
| `HOST` | `0.0.0.0` | Server bind address (read by `server.py`) |
| `PORT` | `7860` | Server port (read by `server.py`) |

Everything else is in `Backend/config.py` and is safe to commit:

| Setting | Default | Description |
|---|---|---|
| `FUSION_MODE` | `security_first` | Fusion strategy: `security_first`, `weighted`, `max`, `adaptive`, `rl_adaptive` |
| `VIDEO_WEIGHT` | `0.95` | Video model weight in fusion |
| `AUDIO_WEIGHT` | `0.05` | Audio model weight in fusion |
| `FAKE_THRESHOLD` | `0.5` | Above this → Fake verdict |
| `MISMATCH_THRESHOLD` | `0.3` | Modality disagreement that triggers SUSPICIOUS |
| `NUM_FRAMES_TO_EXTRACT` | `10` | Frames extracted per analysis cycle |
| `RL_LEARNING_RATE` | `0.05` | RL weight adaptation speed |
| `CVIT_FP16` | `False` | Half-precision inference (faster on GPU, fixes some OOM) |
| `ALLOWED_URL_HOSTS` | YouTube, Instagram | Hosts accepted by `/analyze_url` |

---

## Demo

🎥 **[Watch the demo video](https://drive.google.com/file/d/1z6QpgZU6E8M2_QBSol3ek60e4_KhP6xE/view)** — the system running end to end.

Additional screen recordings of the Android overlay and the file-upload flow
exist locally as `CVIT_DF/overlay.mp4` and `CVIT_DF/upload.mp4`; they are no
longer tracked in git — see [docs/data/MEDIA.md](docs/data/MEDIA.md).

Screenshots and evaluation results are in [docs/FinalReport.pdf](docs/FinalReport.pdf).

---

## Docs

| Document | What's in it |
|---|---|
| [docs/architecture/architecture.md](docs/architecture/architecture.md) | System architecture, module-level design, data flow through the WebSocket cycle, key design decisions |
| [docs/requirements/functional.md](docs/requirements/functional.md) | Functional requirements FR-01 … FR-09 with acceptance criteria |
| [docs/deployment/deployment.md](docs/deployment/deployment.md) | Deployment: local, systemd, Hugging Face Spaces, nginx reverse proxy, env var reference, health verification |
| [docs/data/MEDIA.md](docs/data/MEDIA.md) | Inventory of the media files removed from git, their Drive locations, and the usage-rights questions still open |
| [docs/handover/HANDOVER_FIXES.md](docs/handover/HANDOVER_FIXES.md) | What the Dec 2026 handover pass changed, per checklist item, and what still needs a human |
| [docs/FinalReport.pdf](docs/FinalReport.pdf) | Final report (previous batch, May 2026): methodology, evaluation, screenshots |
| [docs/presentation.pdf](docs/presentation.pdf) | Project presentation slides (previous batch) |
| [HANDOVER_CHECKLIST.md](HANDOVER_CHECKLIST.md) | Handover status by area, known issues, roadmap, contribution guidelines |
| [CHANGELOG.md](CHANGELOG.md) | Version history (semantic versioning) |
| [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) | Third-party model, dataset and library attributions |
| [frontend/README.md](frontend/README.md) | Android client: build, permissions, usage, module responsibilities |

> Design diagrams (draw.io/Figma sources) and per-sprint records are **planned,
> not written** — the architecture doc has text diagrams only. See
> `HANDOVER_CHECKLIST.md` items 4.1.4 and 11.1.1.

---

## FAQ / Common Issues

**Q: Server crashes on startup with `ModuleNotFoundError: face_recognition`**
> Install dlib first: `conda install -c conda-forge dlib`, then `pip install face-recognition==1.3.0`. This is the single most common setup failure — conda is by far the most reliable route.

**Q: `conda env create -f Backend/environment.yml` fails to resolve on macOS/Windows**
> Expected. `environment.yml` pins Linux + CUDA 12.1 package builds. Use Docker (Option B) or build from `Backend/requirements.txt` with the CPU torch build.

**Q: CUDA out of memory**
> Set `CVIT_FP16 = True` in `Backend/config.py` to use half-precision inference. Also check nothing else is holding VRAM, and never raise `--workers` above 1.

**Q: `models_loaded` is false / weights fail to load**
> Confirm both `.pth` files are in `Backend/weight/` (not `Backend/model/`) and are complete — the VAE file alone is ~2.6 GB, so a truncated download is a common cause. `./scripts/setup.sh --check` verifies this.

**Q: Audio model downloads on first run**
> The Wav2Vec2 model is auto-downloaded from HuggingFace (~360 MB). Ensure internet access on first run.

**Q: `/analyze_url` returns 400 for a valid link**
> Only YouTube and Instagram hosts are allowed (`ALLOWED_URL_HOSTS` in `Backend/config.py`). Videos over 10 minutes or 200 MB are rejected by design. yt-dlp also breaks whenever YouTube changes its streams — upgrading `yt-dlp` is usually the fix.

**Q: `feedback_data.jsonl` grows large**
> This is the RL training log. It is safe to delete it — the system will recreate it. Save `rl_weights.json` separately if you want to keep learned weights.

---

## Maintainers

**Current team (2026):**

| Name | Contact |
|---|---|
| Archit Jaju | archit.jaju@iiitb.ac.in |
| Sanyam Verma | sanyam.verma@iiitb.ac.in |
| Pushkar Kulkarni | pushkarJitendra.kulkarni@iiitb.ac.in |

**Previous batch (Feb–May 2026):** Ajitesh Kumar Singh, Vaibhav Bajoriya

Project guide: TODO. See `HANDOVER_CHECKLIST.md` for handover status and
`docs/handover/HANDOVER_FIXES.md` for what the latest pass changed.

---

## License

Apache License 2.0 — see [LICENSE](LICENSE).

Third-party models, datasets and libraries are credited in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
