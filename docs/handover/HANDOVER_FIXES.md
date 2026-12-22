# Handover Fixes — December 2026

What the pre-handover pass on branch `handover-fixes` changed, mapped to the
item numbers in `DeepFake_Detection_Handover_Checklist_v2.docx` (PHC-001 v1.0,
21 Dec 2026, owner Sundar N).

**Goal:** the next batch can clone the repository and run it using only the docs
and one setup script.

| Date | Branch | Base commit |
|---|---|---|
| 22 Dec 2026 | `handover-fixes` | `93bc07b` (29 Sep 2026) |

**Status key** — `done`: finished and verified · `partial`: the repo-side work is
finished but something outside the repo is still needed · `needs human`: cannot
be done from the repository at all.

---

## Changes by checklist item

| Item | What changed | File path(s) | Status |
|---|---|---|---|
| **2.2** Features list | Added the YouTube/Instagram **URL analysis** feature (built Sep 2026, never documented) and the ETA countdown to the Features table. Removed the "Gradio UI" row — `gradio_app.py` is not in the repository | `README.md` | **done** |
| **2.4** Prerequisites | New **Supported Platforms** table: Linux + NVIDIA tested, Linux CPU slow, macOS/Windows best effort via Docker. The host OS was previously unstated even though `environment.yml` pins Linux + CUDA 12.1 builds only. Hardware minimums stated (4 GB VRAM, 8 GB RAM, 5 GB disk) | `README.md` | **done** |
| **2.5** Setup instructions | Clone URL corrected to `sanyamvermaa/DeepfakeDetectionApp` (was the old `Transyltooniaa` fork). Weights location made consistent — **`Backend/weight/`** everywhere, which is what the code reads; the old text said `Backend/model/` and then showed `Backend/weight/` two lines later. Weights Drive link moved into the README (was buried in `Backend/weight/Instruction.txt`). Quick Start restructured into three ordered options: setup script → Docker → manual. `Backend/requirements.txt` now exists, so the reference to it is no longer broken | `README.md`, `Backend/requirements.txt` | **done** |
| **2.7** Screenshots / demo link | New **Demo** section linking the demo video. Notes that `CVIT_DF/overlay.mp4` and `upload.mp4` are local-only now | `README.md` | **partial** — video linked; inline screenshots in the README still missing |
| **2.9** Maintainer contacts + docs link | New **Maintainers** section (Archit Jaju, Sanyam Verma, Pushkar Kulkarni; previous batch named) and a **Docs** section linking every file in `docs/` | `README.md` | **partial** — emails are `TODO`; only the team can supply them |
| **6.2** No unnecessary files | **~86 MB of media untracked** with `git rm --cached` (local copies kept): `CVIT_DF/*.mp4`, `CVIT_DF/input_video/`, `CVIT_DF/test_videos/`, `frontend/received_data/`. `.gitignore` extended to cover all four plus local `*.log` files. History deliberately **not** rewritten | `.gitignore`, `docs/data/MEDIA.md` | **done** |
| **6.7** No hard-coded paths, secrets or dead code | `GEMINI_API_KEY` and `USE_GEMINI` now come from the environment, so no key ever has to be edited into source. Code and full git history re-scanned: no keys or tokens | `Backend/config.py`, `.env.example` | **partial** — the unused `ADVANCED_RL_*` settings in `config.py` are still there (`advanced_rl` fusion mode is not implemented). Left alone as out of scope |
| **6.8** Builds and runs from a fresh clone | Both known blockers fixed: `Backend/requirements.txt` created, and the Android **Gradle wrapper** (`gradlew` + `gradle-wrapper.jar`) added — only `gradlew.bat` had been committed, so command-line builds were impossible on Linux/macOS. Verified: cloned the branch to a temp folder, `scripts/setup.sh --check` behaves correctly, and the server starts and answers `/health` with `{"status":"ok","models_loaded":true}` | `Backend/requirements.txt`, `frontend/app/android/gradlew`, `frontend/app/android/gradle/wrapper/gradle-wrapper.jar` | **partial** — see [Verification](#verification-what-was-actually-tested); a full install on a clean Linux GPU machine is still untested |
| **7.1** Dependency file present | `Backend/requirements.txt` created from the `pip:` section of `environment.yml` with identical pins, plus the conda-supplied Python packages a pip-only install still needs. Header documents the two traps: dlib/face_recognition/ffmpeg are far easier via conda, and torch needs the CUDA-matched build | `Backend/requirements.txt` | **done** |
| **7.2** Versions specified | Every requirement pinned `==`. `environment.yml` was already fully pinned | `Backend/requirements.txt` | **partial** — still Linux + CUDA 12.1 only; there is no pinned set that resolves on macOS/Windows. Docker is the answer, not a second lock file |
| **7.3** `.env.example` included | Rewritten as a **real `KEY=value` file**. It was Markdown prose with fenced code blocks and could not be copied to `.env`; the notes became `#` comments. `.env` confirmed gitignored | `.env.example`, `.gitignore` | **done** |
| **7.4** Environment variables documented | `.env.example` documents all four variables; README gained a Configuration table splitting `.env` variables from `config.py` settings | `.env.example`, `README.md` | **done** |
| **7.5** Setup verified on a clean machine | `scripts/setup.sh --check` added for exactly this, and exercised against a fresh clone | `scripts/setup.sh` | **partial** — verified on macOS/arm64 only. Needs a run on a clean Linux + NVIDIA box, which is the only tested configuration |
| **7.6** Supported OS stated | See 2.4 | `README.md` | **done** |
| **8.8** Sample data anonymised | `frontend/received_data/` (15 screen-capture frames + 15 audio clips) untracked and gitignored. It is debug output from one session, not sample data — it may contain whatever was on the phone screen and audible in the room | `.gitignore`, `docs/data/MEDIA.md` | **needs human** — somebody must look at all 30 files for personal data and then delete the local copies. Cannot be delegated |
| **14.3** Demo video (mandatory) | Demo video linked from the README | `README.md` | **partial** — the demo video exists; the **mandatory setup + code walkthrough recording (item 20.7) does not**. `CVIT_DF/overlay.mp4` and `upload.mp4` are of unconfirmed provenance and do not satisfy this |
| **16.1** Version tags | **No tag created, as instructed.** The command is in [After merge](#after-merge-tagging) below | — | **needs human** — tag after the branch merges |
| **16.2** CHANGELOG maintained | New `[1.1.0] - 2026-12` entry covering the Sep 2026 features (ETA countdown, URL analysis, timeout fix) and all of this pass, ending with the gaps this release documents rather than fixes. Annotated the stale `gradio_app.py` line in `[1.0.0]` instead of rewriting history | `CHANGELOG.md` | **done** |
| **19.1** License file | Root `LICENSE` added — a byte-identical copy of `frontend/LICENSE` (Apache 2.0), so the whole repo is covered and not just the Android client | `LICENSE` | **partial** — the copyright appendix still reads `[yyyy] [name of copyright owner]`; naming the holder is an institute-policy decision |
| **19.2** Third-party attributions | `THIRD_PARTY_NOTICES.md` created, crediting GenConViT (with BibTeX), `garystafford/wav2vec2-deepfake-voice-detector`, face_recognition + dlib, yt-dlp, Gemini, ffmpeg and the library tree. Licences checked against upstream rather than assumed; unconfirmed ones are marked | `THIRD_PARTY_NOTICES.md` | **done** |
| **21.1** Docker setup (mandatory) | `Backend/Dockerfile` on `pytorch/pytorch:2.5.1-cuda12.1-cudnn9-runtime`, matching the `torch 2.5.1+cu121` pin. Installs cmake + build-essential (dlib builds from source), ffmpeg and libgl1; filters torch/torchvision/triton/nvidia-* out of the pip install because the base image already provides them and the `+cu121` local version is not on PyPI. Non-root user, port 7860, `uvicorn --workers 1`, weights mounted not baked in. `docker-compose.yml` has the NVIDIA GPU reservation, the weights volume and `env_file: .env`; `docker-compose.cpu.yml` is the documented CPU-only override. `Backend/.dockerignore` added | `Backend/Dockerfile`, `Backend/.dockerignore`, `docker-compose.yml`, `docker-compose.cpu.yml` | **partial** — static checks pass (`docker build --check` clean, both compose files validate). The **image build did not complete on this machine**: the base image is linux/amd64-only and this is an arm64 Mac, so it only runs under emulation. See [Verification](#verification-what-was-actually-tested) |
| **21.2** Setup automation script (mandatory) | `scripts/setup.sh`: checks for conda (probing the usual install prefixes, since `conda` is often a non-exported shell function) or falls back to `python3.10`; creates/updates the `deepfake` env, or builds `.venv` from `requirements.txt`; copies `.env.example` to `.env` if absent; downloads the weights with `gdown`, skipping what is already there and flattening gdown's nested output, then asserts both `.pth` files; prints the exact start and `curl /health` commands. `set -euo pipefail`, so it stops at the first error. `--check` verifies env (including importing the ten runtime modules), weights and `.env` without changing anything. `scripts/setup.ps1` mirrors it on Windows | `scripts/setup.sh`, `scripts/setup.ps1` | **partial** — `setup.sh` tested (see below). `setup.ps1` is **untested**: no PowerShell on this machine |
| **22.3** Large files in shared storage | `docs/data/MEDIA.md` inventories all 49 untracked files with sizes, purpose and a `Drive link: TODO` per file, plus restore instructions. Records that `CVIT_DF/input_video/` holds real and deepfaked clips of identifiable public figures whose source and usage rights are unrecorded | `docs/data/MEDIA.md` | **partial** — the files are out of git but **not yet on Drive**; every link is still `TODO` |

---

## Also changed (not in the requested item list)

| What | File(s) | Why |
|---|---|---|
| `.env` is now actually loaded | `Backend/config.py` | `.env.example` had existed for months and nothing read it. `config.py` loads the repo-root `.env` with `python-dotenv` (already pinned), reads `GEMINI_API_KEY` (`""`) and `USE_GEMINI` (`False`), lets real shell variables win, and degrades gracefully when `python-dotenv` is absent. `HOST`/`PORT` left exactly as `server.py` had them |
| `Config.validate()` guard | `Backend/config.py` | Rejects `USE_GEMINI=true` with an empty key — previously that combination failed later, inside the detector |
| `Config.env_file_loaded()` | `Backend/config.py` | Lets `setup.sh --check` report where configuration came from |
| `HANDOVER_CHECKLIST.md` corrected | `HANDOVER_CHECKLIST.md` | It claimed `Backend/requirements.txt` ✅ while the file did not exist; pointed at a `fusion/` folder that was never created; listed torch 2.10 / transformers 5.3 / FastAPI 0.135 against actual pins of 2.5.1+cu121 / 5.6.2 / 0.136.1; referenced `docs/design/`, `docs/sprints/` and `gradio_app.py`, none of which exist; and offered a starter Dockerfile that could not have built (CUDA 11.8 / torch 2.1.0 base, installing a missing `requirements.txt`) |
| New §21, "This Team's Handover" | `HANDOVER_CHECKLIST.md` | Records this batch's work, decisions, challenges, lessons and an open-items table with owners (checklist 20.1–20.5) |
| Android build docs | `frontend/README.md` | States the JDK 17/21 requirement — AGP refuses Java 11, Gradle 8.5 refuses Java 22+, which is exactly what blocked regenerating the wrapper — and documents three ways to restore the wrapper |

---

## Verification — what was actually tested

Tested on macOS 15 / arm64, **without conda**. That is not the project's target
platform, so read the gaps accordingly.

### Passed ✅

| Check | Result |
|---|---|
| Fresh clone of the branch | Clones cleanly; all 13 new/changed key files present; `scripts/setup.sh` keeps its executable bit; untracked media correctly absent |
| `scripts/setup.sh --help` | Prints usage |
| `scripts/setup.sh --check` on a fresh clone | Correctly reports the 4 expected gaps (no env, both weights missing, no `.env`) and exits non-zero |
| `scripts/setup.sh --check` with weights present | Correctly detects both `.pth` files and reports their sizes |
| `setup.sh` step (c), `.env` creation | Creates `.env` from `.env.example`; idempotent on a second run |
| `setup.sh` step (d), weight skipping | Skips both files when already present, as required |
| `setup.sh` step (e), run instructions | Prints the correct start and `curl /health` commands |
| `.env` loading | `GEMINI_API_KEY` and `USE_GEMINI` read from `.env`; shell variables override the file; missing `python-dotenv` degrades gracefully |
| `Config.validate()` guard | Correctly rejects `USE_GEMINI=true` with an empty key |
| `.env.example` parses as a real env file | All four keys parse as `KEY=value` |
| `.gitignore` entries | `git check-ignore` confirms all media paths, `.env` and `*.log` are ignored |
| Gradle wrapper | `./gradlew --version` prints Gradle 8.5 |
| Dockerfile lint | `docker build --check` — no warnings except the expected arm64-host platform note |
| Compose files | `docker compose config` validates both the GPU stack and the CPU override; `deploy: !reset {}` correctly removes the NVIDIA reservation |
| **Server starts and serves** | Models loaded in 50 s (both GenConViT heads + Wav2Vec2, CPU). `/health` → `{"status":"ok","models_loaded":true}`. `/`, `/stats` and `/docs` all respond |
| `/analyze_url` host allow-list | Correctly rejects a non-allowed host: `"Only YouTube and Instagram links are supported"` |
| Documented torch trap | Confirmed `torch==2.5.1+cu121` is unresolvable from PyPI while plain `2.5.1` is — exactly what the `requirements.txt` header and `setup.sh` hints say |

### Not verified ❌

| Check | Why | Who can |
|---|---|---|
| **Docker image build** | The base image is **linux/amd64 only**; this is an arm64 Mac, so it builds only under QEMU emulation. Attempted three times on 22 Dec 2026 — each run died part-way through the 3.1 GB base-image pull when the Docker Desktop daemon dropped the connection (`failed to receive status: rpc error: code = Unavailable ... EOF`, last attempt at 1.88 GB of 3.11 GB). The emulated apt + pip + dlib-compile layers were never reached. Static checks pass, but *no image was produced*. Treat this as a limitation of the build host, not a known fault in the Dockerfile | Anyone on a Linux/amd64 machine: `docker build -t deepfake-backend ./Backend` — expect ~15-20 min, most of it the dlib compile |
| **`scripts/setup.ps1`** | No PowerShell on this machine. Written to mirror `setup.sh`, but **never executed** | Anyone on Windows |
| **Full `setup.sh` (not `--check`)** | No conda here, and the pip fallback cannot succeed: `torch==2.5.1+cu121` does not exist for macOS/arm64. The script fails with the correct, documented hint — which is the right behaviour, but it is not a successful install | Anyone on Linux + NVIDIA |
| **conda env creation** | Same reason — `environment.yml` pins Linux + CUDA 12.1 builds | Anyone on Linux |
| **`gdown` weight download** | The weights were already present locally, so the download path was never exercised end to end — only the skip path | Anyone starting from scratch |
| **GPU inference** | No NVIDIA GPU. The server ran and loaded models on **CPU** | Anyone with a GPU |
| **Android build** | `./gradlew --version` works, but `assembleDebug` was not run | Anyone with the Android SDK |

> The single most valuable next check: run `./scripts/setup.sh` from a fresh
> clone on a clean **Linux + NVIDIA** machine, which is the only configuration
> this project is known to work on. Everything above was tested on a platform the
> project does not officially support.

---

## Still needs a human

Nothing below can be done from inside the repository.

### 1. Transfer the repository — **only Sanyam can do this**

The repo is on a personal GitHub account (`sanyamvermaa/DeepfakeDetectionApp`).
Move it to a GitHub organisation or the guide's account:

> **GitHub → repository → Settings → scroll to Danger Zone → Transfer ownership**

Checklist items **18.6**, **15.1.1**. Only the account owner can do this; it
cannot be delegated. Afterwards, add the incoming batch as collaborators and
remove the outgoing team's access once the handover is accepted (**15.2.4**).

### 2. Upload the media files to Drive and fill in the links

The 49 files are out of git but nowhere else yet. Every link in
`docs/data/MEDIA.md` reads `Drive link: TODO`.

Before uploading, resolve the usage-rights questions in that file — especially
for `CVIT_DF/input_video/`, which holds real **and deepfaked** footage of
identifiable public figures with no recorded source or licence. Research
deepfake datasets are typically research-use-only and forbid redistribution, so
**check before uploading, not after** (**19.5**, **22.1**, **22.3**).

Separately: review all 30 files in `frontend/received_data/` for personal data,
then delete the local copies (**8.8**). They are screen and microphone captures
from a real phone.

Also move the **model weights** Drive folder from a personal account to a
department-owned one (**15.1.5**).

### 3. Record the setup + code walkthrough video

Checklist item **20.7**, marked **mandatory** and cannot be N/A or left open at
sign-off. The demo video (**14.3**) is linked from the README, but a walkthrough
of setup and code is a separate recording and does not exist.

Suggested contents: clone → `./scripts/setup.sh` → server start → `/health` →
one analysis through the Android app → a tour of `detector.py`,
`detectors/fusion_strategy.py` and `config.py`.

### 4. Push the branch and merge it

Nothing on `handover-fixes` has been pushed. Review the commits first, then:

```bash
git push -u sanyam handover-fixes
# open a PR against main, review, merge
```

Note `origin` still points at the old `Transyltooniaa/DeepfakeDetection` fork;
`sanyam` is the current repository. The Sep 2026 commit `93bc07b` is already on
`sanyam/main` and is unpushed only to the old fork.

### After merge: tagging

**Do not tag before the merge.** Once `handover-fixes` is on `main`:

```bash
git checkout main
git pull
git tag -a v1.1.0 -m "v1.1.0 — handover release (Dec 2026)"
git push sanyam v1.1.0
```

Then create a GitHub release from the tag with a source zip (**16.3**, **16.5**),
using the `[1.1.0]` section of `CHANGELOG.md` as the release notes.

### 5. Smaller gaps

| What | Checklist | Note |
|---|---|---|
| Maintainer emails | 2.9 | `TODO` in `README.md` |
| Guide / mentor details, programme, academic year | 1.3, 1.5 | `TODO` in both checklists |
| `LICENSE` copyright holder | 19.3 | Still `[yyyy] [name of copyright owner]` — institute policy |
| Oct–Dec 2026 survey results (101 responses) | 10.6, 22.7 | Not in the repo. Consent forms belong in a restricted department Drive |
| Dec 2026 final report and slides | 14.1, 14.2 | `docs/` holds the previous batch's only |
| Build the Docker image once | 21.1 | On any Linux/amd64 machine, to close out the one unverified mandatory item |
| Run `setup.ps1` once on Windows | 21.2 | Written but never executed |
| GitHub About description and topics | 18.7 | Two minutes in the GitHub UI |
| Log known bugs as GitHub Issues | 13.6, 18.1 | `HANDOVER_CHECKLIST.md` §12 lists them already |

---

## Commits on this branch

| Commit | Subject |
|---|---|
| `f0b340f` | `chore(deps)`: add Backend/requirements.txt generated from environment.yml |
| `5d951b5` | `feat(config)`: load .env and read Gemini settings from the environment |
| `3232ae7` | `feat(scripts)`: add setup.sh and setup.ps1 for fresh-clone setup |
| `ded1c9d` | `build(android)`: add the missing Gradle wrapper (gradlew + wrapper jar) |
| `f68056e` | `chore(repo)`: untrack ~86 MB of media and document it in docs/data/MEDIA.md |
| `6b7ce3d` | `docs(readme)`: correct the setup path and document what actually exists |
| `c9c5e45` | `docs(legal)`: add root LICENSE and THIRD_PARTY_NOTICES.md |
| `ffbfabd` | `docs(changelog)`: add the [1.1.0] - 2026-12 handover release entry |
| `615dcd1` | `docs(handover)`: correct HANDOVER_CHECKLIST.md and add this team's section |
| `165aa2f` | `feat(docker)`: add Dockerfile, compose stacks and .dockerignore |

Nothing was pushed, no history was rewritten, and no files outside the
repository were deleted.
