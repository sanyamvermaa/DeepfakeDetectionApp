# Changelog

All notable changes to the DeepFake Detection System are documented here.

Format: [Semantic Versioning](https://semver.org/) — `[version] - YYYY-MM-DD`

---

## [1.1.0] - 2026-12

Handover release for the Dec 2026 batch transition. Two groups of changes: the
features built in Sep 2026, and the repository/documentation work needed to make
the project reproducible from a fresh clone.

### Added

**Features (Sep 2026)**
- **URL analysis** — `/analyze_url` accepts a YouTube or Instagram link,
  downloads it with `yt-dlp` and analyses it as an asynchronous job;
  `/analyze_url_status/{job_id}` reports `queued` → `downloading` → `analyzing`
  → `done`. Guarded by a host allow-list, a 10-minute duration cap, a 200 MB
  size cap and a 120 s download timeout (`Backend/utils/url_downloader.py`)
- **ETA countdown** — long-running analyses report a live progress estimate back
  to the client instead of appearing to hang
- Android support for both of the above

**Setup and packaging**
- `scripts/setup.sh` — one-command setup from a fresh clone: finds conda (or
  falls back to python3.10 + pip), builds the `deepfake` env, creates `.env`,
  downloads the ~3 GB of weights with `gdown` and prints the run/test commands.
  `--check` verifies an existing install without changing anything
- `scripts/setup.ps1` — the Windows counterpart (best effort)
- `Backend/requirements.txt` — generated from the pip section of
  `environment.yml` with identical pins, plus the conda-supplied packages a
  pip-only install still needs. Previously referenced by the README but absent
- `Backend/Dockerfile` — CUDA 12.1 base matching `torch 2.5.1+cu121`, builds
  dlib from source, runs as a non-root user, weights mounted not baked in
- `docker-compose.yml` with the NVIDIA GPU reservation, weights volume and
  `env_file: .env`; `docker-compose.cpu.yml` as a CPU-only override
- `Backend/.dockerignore`
- Android Gradle wrapper: `gradlew` and `gradle/wrapper/gradle-wrapper.jar`.
  Only `gradlew.bat` had been committed, so command-line builds were impossible
  on Linux and macOS

**Documentation**
- Root `LICENSE` (Apache 2.0) — previously only `frontend/LICENSE` existed
- `THIRD_PARTY_NOTICES.md` crediting GenConViT, the Wav2Vec2 audio model,
  face_recognition/dlib, yt-dlp and the rest of the dependency tree
- `docs/data/MEDIA.md` — inventory of the media files removed from git, with
  Drive placeholders and the unresolved usage-rights questions
- `docs/handover/HANDOVER_FIXES.md` — what this pass changed, per checklist item
- README gained Supported Platforms, Demo, Docs, Maintainers, a URL-analysis
  section and an explanation of what `CVIT_DF/` is for

### Changed
- **`.env` is now actually loaded.** `Backend/config.py` reads the repo-root
  `.env` via `python-dotenv` and takes `GEMINI_API_KEY` (default `""`) and
  `USE_GEMINI` (default `False`) from the environment. Enabling Gemini no longer
  means editing source. Real environment variables override the file, and a
  missing `python-dotenv` degrades gracefully
- `.env.example` rewritten as a real `KEY=value` file — it was Markdown prose
  and could not be copied to `.env`
- `Config.validate()` rejects `USE_GEMINI=true` with an empty API key
- README: clone URL corrected to `sanyamvermaa/DeepfakeDetectionApp`; the
  weights location is now consistently `Backend/weight/` (the old text said
  `Backend/model/` in one place and `Backend/weight/` two lines later); the
  weights Drive link is in the README instead of only in
  `Backend/weight/Instruction.txt`
- `HANDOVER_CHECKLIST.md`: corrected the wrong paths and claims it carried
- `frontend/README.md`: states the JDK 17/21 requirement and documents how to
  regenerate the Gradle wrapper

### Removed
- References to things that do not exist in the repository: `gradio_app.py` and
  the Gradio UI (listed as a feature and used in the manual test procedure),
  `docs/design/`, `docs/sprints/`. The two that are intended rather than
  abandoned are now marked "planned"
- **~86 MB of media untracked** from git (`git rm --cached`, local copies kept):
  `CVIT_DF/*.mp4`, `CVIT_DF/input_video/`, `CVIT_DF/test_videos/` and
  `frontend/received_data/`. Git history was deliberately **not** rewritten, so
  existing clones and forks still work. See `docs/data/MEDIA.md`

### Fixed
- **Analysis timeout** on long videos (Sep 2026)
- `.gitignore` now covers the untracked media and local `*.log` files

### Known gaps at this release
Documented rather than fixed — see `docs/handover/HANDOVER_FIXES.md`:
- No automated tests (checklist 10.1, 10.2)
- No API authentication; CORS allows all origins (13.4)
- Usage rights for the public-figure clips in `CVIT_DF/input_video/` are
  unrecorded (19.5)
- `frontend/received_data/` needs a manual review for personal data before the
  local copies are deleted (8.8)
- The repository is still on a personal GitHub account (18.6)

---

## [1.0.0] - 2026-05

### Added
- **GenConViT (CVIT) video detector** — ED + VAE dual-head architecture for per-frame deepfake scoring
- **Wav2Vec2 audio detector** — HuggingFace `garystafford/wav2vec2-deepfake-voice-detector` pipeline
- **FastAPI server** with REST + WebSocket endpoints
- **WebSocket streaming endpoint** (`/ws/analyze`) for continuous Android camera streaming
- **Batch prediction endpoint** (`/predict_batch`) — primary Android app endpoint
- **File upload analysis** (`/analyze_file`) — supports image (JPEG/PNG) and video (MP4/MOV/AVI)
- **Security-first fusion strategy** — detects face-swap and voice-clone attack patterns via modality mismatch
- **Weighted, Max, and Adaptive fusion strategies** as configurable alternatives
- **RL adaptive fusion system** — gradient-based weight learning from user feedback (shadow mode by default)
- **Feedback endpoint** (`/feedback`) — collects user corrections; persists to `feedback_data.jsonl`
- **Gemini LLM watermark detector** — checks frames for AI generation watermarks (Veo etc.)
- **Watermark override logic** — Gemini confidence > 0.75 forces Fake verdict at 90%+
- **Person/face presence check** (`/check_person`) — lightweight OpenCV detection for Android auto-start
- **Verified media storage** (`/verify`) — saves user-labeled real/fake samples to local dataset
- **Gradio web UI** (`gradio_app.py`) for browser-based testing — *note: `gradio_app.py` is not present in the repository as of v1.1.0; it was either never committed or removed. Do not rely on it.*
- **Central config module** (`config.py`) with all tuneable parameters
- **RL weight persistence** (`rl_weights.json`) — weights survive server restarts
- **Full conda environment** (`environment.yml`) with pinned dependencies

### Architecture
- Single-worker GPU-safe inference with `threading.Lock` to prevent concurrent OOM
- Async WebSocket with three concurrent tasks: receiver, analyzer, status sender
- Parallel LLM watermark check via `ThreadPoolExecutor` alongside model inference

---

## [0.3.0] - 2026-04 (pre-release)

### Added
- Android client WebSocket integration with CameraX frame streaming
- Audio chunking and WAV transmission from Android microphone

### Changed
- Switched primary fusion from weighted to security-first
- Increased video weight from 0.70 to 0.95 based on audio reliability evaluation

---

## [0.2.0] - 2026-03 (pre-release)

### Added
- RL adaptive fusion system with feedback loop
- `/feedback` endpoint and `FeedbackDatabase` JSONL store
- Gemini API integration for optional LLM-based analysis

### Fixed
- GenConViT VAE head weight loading on CPU fallback

---

## [0.1.0] - 2026-02 (initial)

### Added
- Basic FastAPI server with `/predict` endpoint
- GenConViT video model integration
- Wav2Vec2 audio model integration
- Simple weighted fusion (70% video / 30% audio)
