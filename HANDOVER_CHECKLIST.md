# 📋 Project Handover Checklist — DeepFake Detection System

> **Status key:** ✅ Done &nbsp;|&nbsp; ⚠️ Partial &nbsp;|&nbsp; ❌ Missing &nbsp;|&nbsp; ➡️ Next batch action

---

## 🧭 0. Project Overview

| Field | Details |
|---|---|
| **Project Title** | Real-Time Multimodal DeepFake Detection System (Android app: DeepGuard) |
| **Problem Solved** | Detects AI-generated (deepfake) video and audio in near real-time via Android screen + microphone streaming |
| **Repository** | https://github.com/sanyamvermaa/DeepfakeDetectionApp — forked from `Transyltooniaa/DeepfakeDetection`. ➡️ Still on a personal account; must move to an org or the guide's account |
| **Duration** | First batch Feb–May 2026; current batch Sep–Dec 2026 |
| **Guide / Mentor** | *(add mentor details)* |
| **Team Members** | Current: Archit Jaju, Sanyam Verma, Pushkar Kulkarni. Previous: Ajitesh Kumar Singh, Vaibhav Bajoriya |

---

## 📘 1. README

| Item | Status | Note |
|---|---|---|
| Project overview | ✅ | See `README.md` |
| Features list | ✅ | Table with all features |
| Tech stack | ✅ | Backend + Frontend |
| Quick start / setup | ✅ | Conda + pip instructions |
| Run instructions | ✅ | Server (`python server.py`). **Not** Gradio — `gradio_app.py` is not in the repo |
| API reference | ✅ | All endpoints documented, including `/analyze_url` and `/analyze_url_status` |
| Screenshots / demo | ✅ | Demo video linked from `README.md` › Demo; screenshots in `docs/FinalReport.pdf`. ➡️ Inline images still nice-to-have |
| FAQ / common issues | ✅ | Common setup gotchas covered |

---

## ⚙️ 2. Requirements Documentation

### Functional Requirements ✅ (see `docs/requirements/functional.md` + `FinalReport.pdf`)

- Real-time video deepfake detection via WebSocket streaming
- Audio deepfake detection (concurrent with video)
- Single-frame and batch-frame REST endpoints
- File upload analysis (image + video)
- Face/person presence check (lightweight)
- AI watermark detection via Gemini LLM
- User feedback collection and RL-based weight adaptation
- Verdict categories: Real / Fake / Suspicious

### Non-Functional Requirements ✅

- Inference target: <10s per 15-frame batch
- Single GPU worker (model shared across requests via inference lock)
- Concurrent WebSocket clients supported via asyncio
- Security-first fusion detects split-modality attacks
- Weights and feedback persist across restarts (`rl_weights.json`, `feedback_data.jsonl`)

### Software Requirements ✅

| Layer | Stack |
|---|---|
| Language | Python 3.10, Kotlin (Android) |
| Video model | GenConViT (timm 0.6.5, torch 2.5.1+cu121) |
| Audio model | Wav2Vec2 (transformers 5.6.2, HuggingFace) |
| Web server | FastAPI 0.136.1 + Uvicorn 0.46.0 |
| Face detection | face-recognition 1.3.0, dlib 20.0.1 |
| URL download | yt-dlp 2026.8.19 + ffmpeg 8.0.0 |
| Optional LLM | google-genai 1.73.1 (Gemini) |
| Runtime env | Conda `deepfake` (Python 3.10) |

---

## 🧱 3. System Design Documentation

> 📄 See [`docs/architecture/architecture.md`](docs/architecture/architecture.md) and [`docs/FinalReport.pdf`](docs/FinalReport.pdf) for diagrams.
> `docs/design/` does **not** exist — editable diagram sources (draw.io/Figma) are planned, not written.

### High-Level Architecture

```
Android App
  │  Camera frames (JPEG) + mic audio (WAV)
  │  WebSocket / HTTP multipart
  ▼
FastAPI Server  ──────────────────────────────────────────────────────────────
  │                                                                            
  ├── /ws/analyze  (WebSocket — primary)                                       
  ├── /predict_batch  (REST — Android batch)                                   
  ├── /analyze_file   (REST — file upload)                                     
  └── /predict        (REST — single frame legacy)                             
  │
  ▼
DeepFakeDetector (orchestrator)
  ├── CvitDetector        → GenConViT (ED + VAE) → video_fake_score
  ├── AudioDetector       → Wav2Vec2             → audio_fake_score
  ├── WatermarkDetector   → Gemini LLM           → wm_detected (optional)
  └── FusionStrategy      → SecurityFirst / Weighted / Adaptive / RL
          │
          └── RLAdaptiveFusion (shadow learning from /feedback endpoint)
  │
  ▼
JSON Response → Android UI
```

### Module Breakdown

| Module | File | Responsibility |
|---|---|---|
| Orchestrator | `detector.py` | Wires all detectors + fusion |
| Video detector | `detectors/cvit_detector.py` | GenConViT batch inference, face crop, dlib |
| Audio detector | `detectors/audio_detector.py` | Wav2Vec2 pipeline |
| Watermark check | `detectors/watermark_detector.py` | Gemini frame analysis |
| Fusion | `detectors/fusion_strategy.py` | 4 fusion strategies + abstract base. **There is no `fusion/` folder** |
| RL system | `detectors/rl_system.py` | Gradient-based weight learning, feedback DB |
| Server | `server.py` | FastAPI + WebSocket endpoints |
| Config | `config.py` | All tuneable parameters |
| Utils | `utils/video_processor.py` | Frame extraction (OpenCV) |
| Utils | `utils/audio_processor.py` | Audio extraction (moviepy/librosa) |
| Utils | `utils/url_downloader.py` | yt-dlp download + host validation for `/analyze_url` |

---

## 🏗️ 4. Architecture Documentation

> 📄 Full architecture diagrams in [`docs/FinalReport.pdf`](docs/FinalReport.pdf).

### Key Design Decisions

| Decision | Rationale |
|---|---|
| **Security-first fusion as default** | Detects split-modality attacks (face-swap + real audio) that weighted average would miss |
| **GenConViT as primary model** | State-of-the-art transformer-CNN hybrid; outperforms XceptionNet on FaceForensics++ |
| **Video weight 0.95, audio 0.05** | Audio deepfake detector is less reliable on short clips; video dominates |
| **RL in shadow mode by default** | Avoids production risk; weights are learned but only applied when `FUSION_MODE=rl_adaptive` |
| **Inference lock (single thread)** | GPU VRAM is shared; concurrent inference causes OOM on consumer GPUs |
| **WebSocket streaming** | Allows continuous analysis without per-request HTTP overhead |
| **Gemini watermark as override** | High-confidence watermark detection (>0.75) always overrides model output to Fake |

---

## 💻 5. Codebase Readiness

| Item | Status | Note |
|---|---|---|
| Clean folder structure | ✅ | `Backend/`, `frontend/`, `docs/` |
| No unnecessary files | ✅ | ~86 MB of media untracked in v1.1.0 (`git rm --cached`, local copies kept) — see [`docs/data/MEDIA.md`](docs/data/MEDIA.md). `__pycache__/` and `.DS_Store` are gitignored |
| Naming conventions | ✅ | Snake_case modules, PascalCase classes |
| Comments for complex logic | ✅ | Fusion strategies, RL update logic documented |
| Docstrings | ✅ | All public methods have docstrings |
| No secrets in code | ✅ | `GEMINI_API_KEY` now read from `.env`, never from source. Code and full git history scanned 22 Dec 2026: no keys or tokens |
| No hard-coded paths / dead code | ⚠️ | ➡️ `ADVANCED_RL_*` settings in `config.py` are unused (`advanced_rl` fusion mode is not implemented) |

---

## 📦 6. Dependency & Environment Setup

| Item | Status | File |
|---|---|---|
| pip requirements | ✅ | `Backend/requirements.txt` — **created in v1.1.0**. This row previously claimed ✅ while the file did not exist |
| Full pinned conda env | ✅ | `Backend/environment.yml` (**Linux + CUDA 12.1 only**, Python 3.10, torch 2.5.1+cu121). Will not resolve on macOS/Windows — use Docker |
| `.env.example` | ✅ | Real `KEY=value` file at the project root. It was Markdown prose until v1.1.0 and could not be copied to `.env` |
| `.env` actually loaded | ✅ | **Fixed in v1.1.0.** `Backend/config.py` loads it with `python-dotenv`; `GEMINI_API_KEY` and `USE_GEMINI` come from the environment. Previously `.env` was never read and the key had to be edited into `config.py` |
| Environment vars documented | ✅ | `.env.example`, `README.md` › Configuration, `docs/deployment/deployment.md` §4 |
| Supported OS stated | ✅ | `README.md` › Supported Platforms: Linux tested, macOS/Windows best effort via Docker |
| Verified on a clean machine | ⚠️ | ➡️ `scripts/setup.sh --check` passes; a full fresh-clone install on a clean Linux GPU box is still unverified |
| Third-party licences reviewed | ⚠️ | `THIRD_PARTY_NOTICES.md` added. ➡️ GenConViT's upstream (MIT vs the GPL-3.0 `truemediaorg` fork) still needs confirming |

### Actual environment variables (`.env.example`)
```env
GEMINI_API_KEY=
USE_GEMINI=false
HOST=0.0.0.0
PORT=7860
```

---

## 🗄️ 7. Database Documentation

This project uses **file-based storage only** (no SQL database).

| Storage | File | Purpose |
|---|---|---|
| Feedback log | `Backend/feedback_data.jsonl` | JSONL — one feedback entry per line |
| RL weights | `Backend/rl_weights.json` | Current learned video/audio weights |
| Verified media | `Backend/verified/real/` and `verified/fake/` | User-verified image/video samples |

### Feedback Entry Schema
```json
{
  "timestamp": "ISO-8601 datetime",
  "prediction": { "verdict": "FAKE", "video_fake_score": 0.82, "audio_fake_score": 0.34 },
  "user_label": "FAKE",
  "user_confidence": 1.0,
  "metadata": {}
}
```

---

## 🚀 8. Deployment Documentation

> 📄 See `docs/deployment/` for full steps.

### Local Development
```bash
conda activate deepfake
cd Backend
python server.py
```

### Production (Hugging Face Spaces / bare server)
```bash
uvicorn server:app --host 0.0.0.0 --port 7860 --workers 1
```

> ⚠️ Always use `--workers 1` — the model is not safe for multi-process GPU sharing.

### Hosting Notes
| Platform | Notes |
|---|---|
| Docker (local or server) | ✅ Added in v1.1.0: `Backend/Dockerfile` + `docker-compose.yml` (GPU) / `docker-compose.cpu.yml` (CPU) |
| Hugging Face Spaces | Works with Docker Space; set `PORT=7860` env var |
| Local GPU server | Recommended; CUDA 12.1 required for torch 2.5.1+cu121 |
| CPU-only | Works but inference is ~10× slower |

### Environment Variables for Production
```
HOST=0.0.0.0
PORT=7860
GEMINI_API_KEY=<your-key>   # only if watermark detection needed
```

---

## 🧪 9. Testing

| Item | Status | Note |
|---|---|---|
| Unit tests | ❌ | ➡️ Priority for next batch |
| Integration tests | ❌ | ➡️ Priority for next batch |
| Manual test procedure | ✅ | See below |
| Environment self-check | ✅ | `./scripts/setup.sh --check` verifies env, imports, weights and `.env` |

### Manual Test Checklist
1. Start server: `python server.py`
2. Hit `http://localhost:7860/health` — expect `{"status":"ok"}`
3. Upload a known fake image to `/analyze_file` — expect `prediction: "Fake"`
4. Upload a known real image — expect `prediction: "Real"`
5. Open the Swagger UI at `http://localhost:7860/docs` and exercise the endpoints from the browser
   *(the old step 5 said to use `gradio_app.py`, which is not in the repository)*
6. Submit feedback to `/feedback` — check `rl_weights.json` updates
7. POST a YouTube link to `/analyze_url`, then poll `/analyze_url_status/{job_id}` until `done`

### Suggested Test Files
- Use FaceForensics++ dataset samples for ground-truth testing
- Keep a small local set of verified real/fake clips in `Backend/verified/`

---

## 🧾 10. Sprint Documentation

> 📄 `docs/sprints/` does **not** exist — per-sprint records are planned, not written.
> See [`docs/FinalReport.pdf`](docs/FinalReport.pdf) for the first batch's sprint history and `CHANGELOG.md` for the release-level record.

### Sprint Summary
| Sprint | Focus | Status |
|---|---|---|
| 1 | GenConViT integration + basic API | ✅ Completed |
| 2 | Audio detector + fusion strategies | ✅ Completed |
| 3 | Android WebSocket client + real-time streaming | ✅ Completed |
| 4 | RL feedback system + Gemini watermark | ✅ Completed |
| 5 | Security-first fusion + hardening | ✅ Completed |

---

## 🛣️ 11. Roadmap & Future Work

### High Priority (Next Batch)
- [ ] Add unit tests for detector modules and fusion strategies — **still the single biggest gap**
- [x] ~~Create `.env.example` and move API keys out of `config.py`~~ — **done in v1.1.0**
- [x] ~~Add Docker support (`Dockerfile` + `docker-compose.yml`)~~ — **done in v1.1.0**
- [ ] Implement proper database (SQLite/PostgreSQL) for feedback storage
- [ ] Add authentication to API endpoints (and tighten `allow_origins=['*']`)
- [ ] Pin the HuggingFace audio model revision — currently unpinned, so results drift
- [ ] Resolve usage rights for `CVIT_DF/input_video/` (see [`docs/data/MEDIA.md`](docs/data/MEDIA.md))

### Medium Priority
- [ ] Evaluate newer deepfake models (e.g., CLIP-based, ViT-L)
- [ ] Support real-time audio deepfake streaming (current: batch per cycle)
- [ ] Add explainability layer (heatmaps, attention visualization)
- [ ] Benchmark against FaceForensics++ and DFDC datasets formally

### Low Priority / Nice-to-Have
- [ ] Admin dashboard for monitoring predictions + RL weight evolution
- [ ] Batch evaluation script for offline video files
- [ ] iOS client

---

## 🐞 12. Known Issues & Limitations

| Issue | Severity | Workaround |
|---|---|---|
| `face_recognition` install fails on some systems | High | Install dlib via conda first: `conda install -c conda-forge dlib` |
| Audio analysis unreliable on clips < 2 seconds | Medium | System falls back to video-only verdict |
| GPU OOM on high-res frames | Medium | Resize frames to 224×224 before sending; set `CVIT_FP16=True` |
| No authentication on API | Medium | Deploy behind a reverse proxy (nginx) with auth |
| `feedback_data.jsonl` unbounded growth | Low | Periodically archive or prune old entries |
| Gemini watermark adds ~5s latency | Low | Runs concurrently with model; only noticeable if model is fast |
| Person detection may miss non-frontal faces | Low | Uses OpenCV Haar + HOG; replace with MTCNN for better recall |
| No HTTPS in dev server | Low | Use ngrok or nginx+certbot for production |

---

## 🎥 13. Demo & Presentation

| Item | Status | Location |
|---|---|---|
| Final Report (PDF) | ✅ | `FinalReport.pdf` |
| Presentation slides | ✅ | `Presentation.pdf` |
| Screenshots | ✅ | In `FinalReport.pdf` |

---

## 🔐 14. Access & Credentials Transfer

| Resource | Status | Action Required |
|---|---|---|
| GitHub repository | ➡️ | Transfer ownership / add next batch as collaborators |
| Hugging Face Space | ➡️ | Transfer to team org or share access token |
| Gemini API key | ⚠️ | Rotate and share securely (do NOT commit to repo) |
| GenConViT model weights | ➡️ | Upload to shared cloud storage (weights are too large for GitHub) |

> ⚠️ **Confirm:** No API keys, passwords, or tokens are committed to the repository.

---

## 🔖 15. Versioning & Releases

| Item | Status | Note |
|---|---|---|
| Version tags | ❌ | ➡️ **No git tags exist.** Tag `v1.1.0` after this branch merges: `git tag -a v1.1.0 -m "..." && git push origin v1.1.0` |
| `CHANGELOG.md` | ✅ | Current through `[1.1.0] - 2026-12` |
| Release notes / archive | ❌ | ➡️ Create a GitHub release with a source zip once tagged |

---

## 🤝 16. Contribution Guidelines

### Branching Strategy
```
main          ← stable, production-ready
dev           ← active development
feature/<name> ← new features
fix/<name>    ← bug fixes
```

### Commit Message Format
```
<type>(<scope>): <short description>

Types: feat | fix | refactor | docs | test | chore
Examples:
  feat(fusion): add adaptive confidence-weighted strategy
  fix(audio): handle empty WAV files gracefully
  docs(readme): add model weight download instructions
```

### Pull Request Process
1. Branch off `dev`
2. Open PR against `dev` with description of changes
3. Ensure server starts successfully and manual test checklist passes
4. Merge only after review

---

## 🧹 17. GitHub Hygiene

| Item | Status | Action |
|---|---|---|
| Issues labeled | ➡️ | Label open issues with `bug`, `enhancement`, `question` |
| Dead branches removed | ➡️ | Delete stale feature branches |
| `.DS_Store` removed | ➡️ | Add to `.gitignore` and remove from history |

### Add to `.gitignore`:
```
**/.DS_Store
**/__pycache__/
*.pyc
.env
Backend/verified/
Backend/weight/
```

---

## ⚖️ 18. License

| Item | Status | Note |
|---|---|---|
| License file | ✅ | Root `LICENSE` (Apache 2.0) added in v1.1.0; `frontend/LICENSE` is the identical copy |
| Third-party attributions | ✅ | [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) |
| Copyright holder named | ❌ | ➡️ `LICENSE` still reads `[yyyy] [name of copyright owner]` — fill in per institute policy |
| Dataset licences recorded | ❌ | ➡️ See [`docs/data/MEDIA.md`](docs/data/MEDIA.md) |

---

## 📄 19. Handover Notes

### Key Decisions Explained
- **Security-first fusion was chosen over RL fusion as the production default.** The RL system is in "shadow mode" by default — it collects feedback and learns weights, but doesn't influence predictions unless you set `FUSION_MODE=rl_adaptive`. This was intentional to avoid unpredictable behaviour during demos.
- **Video weight is set to 0.95.** The audio model (`wav2vec2-deepfake-voice-detector`) was found to be less reliable on short clips extracted from phone microphone. Do not increase audio weight without re-evaluating on your test set.
- **The inference lock (`threading.Lock`) is critical.** Do not remove it. Two concurrent requests will cause a CUDA OOM crash on most consumer GPUs.
- **Gemini watermark detection overrides model output.** If confidence > 0.75, the result is forced to Fake ~90–98%. This is intentional and tuned conservatively.

### Challenges Faced
- GenConViT requires `timm==0.6.5` specifically — newer timm versions break the model architecture loading.
- `face-recognition` + `dlib` are notoriously hard to install on Apple Silicon Macs; conda is the only reliable method.
- Android WebSocket + CameraX synchronization required careful buffer management to avoid frame drops.
- Wav2Vec2 model is slow on CPU (~3–5s per clip); a GPU is effectively required for real-time use.

### Lessons Learned
- Always pin exact versions in `environment.yml` for ML projects — even minor updates in `transformers` or `timm` can silently change model outputs.
- Security-first fusion is more robust than simple weighted averaging for adversarial inputs.
- Real-world phone audio is much noisier than dataset audio — the audio model confidence was often low, justifying the low audio weight.

### Tips for Next Batch
- Start by reading `FinalReport.pdf` end-to-end before touching the code.
- Test the server with the Swagger UI at `/docs` before connecting the Android app — it's much faster to iterate. *(The original note said to use the Gradio UI; `gradio_app.py` is not in the repo.)*
- If you want to improve accuracy, focus on the `cvit_detector.py` — the face crop + frame selection logic has room for improvement.
- The `feedback_data.jsonl` file already contains real user feedback collected during the project — use it as a training/evaluation resource.
- Consider replacing `face-recognition` with `InsightFace` — it is faster and easier to install.

### Things to Avoid
- ❌ Do not set `--workers > 1` in uvicorn — the GPU model is not multiprocess-safe.
- ❌ Do not commit `rl_weights.json` or `feedback_data.jsonl` to git if they contain real user data.
- ❌ Do not commit model weight files (`.pth`) — they are too large and are gitignored.
- ❌ Do not enable `FUSION_MODE=rl_adaptive` in production without evaluating the learned weights first.

---

## 🛠️ 20. Misc

| Item | Status | Note |
|---|---|---|
| Dockerfile | ✅ | `Backend/Dockerfile` — CUDA 12.1 base matching torch 2.5.1+cu121 |
| docker-compose | ✅ | `docker-compose.yml` (GPU reservation, weights volume, `env_file: .env`) + `docker-compose.cpu.yml` |
| `.dockerignore` | ✅ | `Backend/.dockerignore` |
| Setup automation script | ✅ | `scripts/setup.sh` (+ `--check`) and `scripts/setup.ps1` |
| Makefile / CLI shortcuts | ❌ | ➡️ Nice-to-have; `scripts/setup.sh` covers the common cases |

### Running it

```bash
cp .env.example .env
docker compose up --build                                          # GPU
docker compose -f docker-compose.yml -f docker-compose.cpu.yml up   # CPU only
```

> The starter Dockerfile that used to sit here was wrong on two counts: it used a
> CUDA 11.8 / torch 2.1.0 base that does not match the pinned `torch 2.5.1+cu121`,
> and it installed from a `requirements.txt` that did not exist. The real
> `Backend/Dockerfile` also installs the system packages dlib needs
> (`cmake`, `build-essential`), plus `ffmpeg` and `libgl1`, and mounts the
> weights rather than baking ~3 GB into the image.

---

## 👥 21. This Team's Handover (Sep–Dec 2026)

> Added by the second batch: **Archit Jaju, Sanyam Verma, Pushkar Kulkarni**.
> Everything above this section was written by the first batch (Ajitesh Kumar
> Singh, Vaibhav Bajoriya) in May 2026 and has been corrected where it was wrong
> — see the v1.1.0 entry in `CHANGELOG.md` for the list.

### What we built

| Change | Where | Notes |
|---|---|---|
| **URL analysis** | `Backend/utils/url_downloader.py`, `/analyze_url`, `/analyze_url_status/{job_id}` | Paste a YouTube/Instagram link instead of uploading a file. Asynchronous job + polling, because download plus inference takes far longer than an HTTP request should. Host allow-list, 10-min duration cap, 200 MB size cap, 120 s download timeout |
| **ETA countdown** | Server status messages + Android overlay | Long analyses report live progress instead of appearing to hang — the most common confusion in user testing |
| **Analysis timeout fix** | `Backend/server.py` | Long videos previously timed out mid-analysis |
| **Repo and setup hardening** | `scripts/`, `Backend/Dockerfile`, `docker-compose*.yml`, `Backend/requirements.txt`, `Backend/config.py` | v1.1.0 — see §20 and the changelog |

### Key decisions we made

- **URL analysis is asynchronous, not a blocking request.** A 10-minute video
  takes minutes to download and analyse. The job + poll pattern keeps the
  Android client responsive and lets the UI show progress. The cost is the
  in-memory `_url_jobs` dict — jobs do not survive a server restart, and there
  is a 30-minute TTL (`JOB_RESULT_TTL_SEC`). A real queue would be the next step.
- **Only YouTube and Instagram are allowed** (`ALLOWED_URL_HOSTS`). This is a
  deliberate allow-list, not a convenience: `/analyze_url` makes the server
  fetch arbitrary URLs on a caller's behalf, which is a server-side request
  forgery risk. **Do not widen it to "any URL".** If more hosts are needed, add
  them explicitly.
- **Duration, filesize and timeout caps exist to stop one request monopolising
  the single GPU worker.** The inference lock means a long job blocks every
  other client. Do not raise the caps without thinking about that.
- **We did not rewrite git history** when untracking the 86 MB of media, even
  though that leaves the old blobs reachable. Rewriting would break every
  existing clone and fork for a 86 MB saving. See `docs/data/MEDIA.md`.

### Challenges we hit

- `yt-dlp` breaks whenever YouTube changes its stream formats. The format string
  in `Config.URL_DOWNLOAD_FORMAT` falls back through three options for that
  reason. **Expect to upgrade `yt-dlp` regularly** — a stale version is the most
  likely cause of a sudden `/analyze_url` failure.
- Modern YouTube serves video and audio as separate streams, so `ffmpeg` is
  genuinely required for merging, not optional.
- Nothing read `.env` despite `.env.example` existing and `python-dotenv` being
  installed — the Gemini key had to be edited into `config.py` every time.
  Fixed in v1.1.0.
- The Android Gradle wrapper jar was never committed, so command-line builds
  were impossible on Linux and macOS. Fixed in v1.1.0.

### Lessons learned

- **Check that config mechanisms are actually wired up.** `.env.example` existed
  for months and looked like working configuration. Nothing loaded it.
- **A checklist can be confidently wrong.** §6 of this document claimed
  `Backend/requirements.txt` ✅ while the file did not exist, §3 pointed at a
  `fusion/` folder that was never created, and §20's starter Dockerfile could
  not have built. Verify each claim against the repo rather than trusting the
  tick.
- **Test on a clean machine early.** Almost every v1.1.0 fix is something that
  only shows up on a fresh clone, not on a machine where the project already runs.

### Priority areas for the next batch

1. **Automated tests.** There are none. The manual checklist in §9 is the only
   safety net, and a refactor of the fusion logic would be unverifiable.
2. **API authentication and CORS.** No auth, `allow_origins=['*']`. Fine on a
   lab network, not fine anywhere else.
3. **Pin the audio model revision.** `Config.AUDIO_MODEL` names a HuggingFace
   repo with no revision, so the model can change under you and results are not
   reproducible.
4. **Finish the data provenance work** in `docs/data/MEDIA.md` — especially the
   usage rights for the public-figure clips (19.5) and the review of
   `frontend/received_data/` (8.8).
5. **Persist URL analysis jobs** outside process memory if URL analysis is going
   to be more than a demo feature.

### Things we would tell our successors

- Run `./scripts/setup.sh --check` first. It tells you in seconds whether the
  environment, the weights and `.env` are in order, which is most setup problems.
- The weights are ~3 GB; the VAE file alone is 2.6 GB. A truncated download is a
  common and confusing failure — it manifests as `models_loaded: false`.
- `CVIT_DF/` is a separate evaluation harness, not part of the server. Read
  `README.md` › What is `CVIT_DF/`? before touching it.
- Do not raise `--workers` above 1, and do not remove the inference lock.
  Both will cause CUDA OOM crashes.

### Open items we are handing over incomplete

| Item | Checklist ref | Owner |
|---|---|---|
| Repository still on a personal GitHub account | 18.6, 15.1.1 | Sanyam (only he can transfer) |
| Media files not yet on Drive; links are `TODO` | 22.3 | Outgoing team |
| Drive folder for weights is on a personal account | 15.1.5 | Outgoing team |
| Demo video recorded; **setup + code walkthrough not** | 20.7 (mandatory) | Outgoing team |
| `frontend/received_data/` not yet reviewed for personal data | 8.8 | Outgoing team |
| Usage rights for `CVIT_DF/input_video/` unrecorded | 19.5 | Outgoing team |
| `v1.1.0` tag not created | 16.1 | After merge |
| Maintainer emails are `TODO` in README | 2.9 | Outgoing team |
| Oct–Dec 2026 survey results (101 responses) not in the repo | 10.6, 22.7 | Outgoing team |
| `LICENSE` copyright holder not named | 19.3 | Per institute policy |
| Guide / mentor details, programme, academic year | 0, 1.3, 1.5 | Outgoing team |

A full account of the v1.1.0 pass — what changed, where, and what still needs a
human — is in [`docs/handover/HANDOVER_FIXES.md`](docs/handover/HANDOVER_FIXES.md).

---

*Originally generated May 2026 (v1.0) by the first batch. Updated December 2026
for v1.1.0 by Archit Jaju, Sanyam Verma and Pushkar Kulkarni.*

> **Note:** the department's controlled version of this checklist is
> `DeepFake_Detection_Handover_Checklist_v2.docx` (PHC-001 v1.0, 21 Dec 2026,
> owner Sundar N), which uses numbered items 1–27. This Markdown file is the
> repo-side working copy; where the two disagree, the .docx governs.
