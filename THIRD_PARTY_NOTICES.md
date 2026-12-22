# Third-Party Notices

The DeepFake Detection System is licensed under the Apache License 2.0 (see
[LICENSE](LICENSE)). It incorporates, depends on, or downloads at runtime the
third-party works listed below. Each remains under its own licence and its
authors retain their rights.

> **Before redistributing this project, or publishing results from it, re-verify
> every licence below against its upstream source.** Licences change, and the
> research models and datasets in particular carry use restrictions that are
> stricter than the code's. Entries marked ⚠️ were not confirmed from a primary
> source and need checking.

---

## 1. Models

### GenConViT — primary video detector

The video detection model, its architecture code (`Backend/model/`,
`CVIT_DF/model/`) and its pretrained weights all derive from GenConViT.

| | |
|---|---|
| **Work** | GenConViT: Deepfake Video Detection Using Generative Convolutional Vision Transformer |
| **Authors** | Deressa Wodajo, Solomon Atnafu, Zahid Akhtar |
| **Paper** | [arXiv:2307.07036](https://arxiv.org/abs/2307.07036) |
| **Upstream code** | https://github.com/erprogs/GenConViT |
| **Pretrained weights** | [Deressa/GenConViT](https://huggingface.co/Deressa/GenConViT) on HuggingFace |
| **Licence** | MIT (upstream `erprogs/GenConViT`) |
| **Used in** | `Backend/model/`, `Backend/detectors/cvit_detector.py`, `CVIT_DF/` |

> ⚠️ **Which copy matters.** The widely-mirrored fork `truemediaorg/GenConViT`
> is **GPL-3.0**, not MIT. GPL-3.0 is incompatible with this project's Apache-2.0
> licensing. Confirm that `Backend/model/` and `CVIT_DF/model/` descend from the
> MIT-licensed `erprogs/GenConViT` and not from that fork before distributing
> anything. This has not been verified — see `HANDOVER_CHECKLIST.md` item 7.7.

The weight files distributed with this project
(`genconvit_ed_inference.pth`, `genconvit_vae_inference.pth`) are **not** in this
repository; they are downloaded from a Google Drive folder. Their provenance —
whether they are the authors' originals or were retrained — is not recorded.
See `HANDOVER_CHECKLIST.md` item 22.4.

If you publish results using this model, cite the paper:

```bibtex
@misc{wodajo2023genconvit,
  title         = {Deepfake Video Detection Using Generative Convolutional Vision Transformer},
  author        = {Deressa Wodajo and Solomon Atnafu and Zahid Akhtar},
  year          = {2023},
  eprint        = {2307.07036},
  archivePrefix = {arXiv},
  primaryClass  = {cs.CV}
}
```

### wav2vec2-deepfake-voice-detector — audio detector

Downloaded from HuggingFace at runtime (~360 MB) on the server's first start;
not vendored in this repository.

| | |
|---|---|
| **Work** | `garystafford/wav2vec2-deepfake-voice-detector` |
| **Author** | Gary A. Stafford |
| **Source** | https://huggingface.co/garystafford/wav2vec2-deepfake-voice-detector |
| **Licence** | Apache-2.0 ⚠️ (per the model card listing — not confirmed from the card itself) |
| **Base model** | Fine-tuned from `Gustking/wav2vec2-large-xlsr-deepfake-audio-classification`, which carries its own terms — check them too |
| **Used in** | `Backend/detectors/audio_detector.py` (`Config.AUDIO_MODEL`) |

Itself derived from Meta AI's **Wav2Vec 2.0** (Baevski et al., 2020), released
under MIT as part of fairseq.

> ⚠️ The model revision is **not pinned** — `Config.AUDIO_MODEL` names the repo
> only, so the server fetches whatever is current. Results are therefore not
> reproducible across time, and the licence could change under you. Pin a
> revision (`HANDOVER_CHECKLIST.md` item 22.4).

### Google Gemini — optional watermark detector

| | |
|---|---|
| **Service** | Google Gemini API, model `gemini-2.5-flash` |
| **Client** | `google-genai` (Apache-2.0) |
| **Terms** | [Google APIs Terms of Service](https://developers.google.com/terms) and the [Gemini API Additional Terms](https://ai.google.dev/gemini-api/terms) |
| **Used in** | `Backend/detectors/gemini_detector.py`, `Backend/detectors/watermark_detector.py` |

Disabled by default (`USE_GEMINI=false`). When enabled, **frames of analysed
video are sent to Google's servers.** That is a data-sharing decision, not just
a configuration flag — consider it before switching it on with anyone's
personal media, and note it in any ethics or privacy review
(`HANDOVER_CHECKLIST.md` items 3.2.6, 24.x).

---

## 2. Face detection

### face_recognition

| | |
|---|---|
| **Work** | `face_recognition` 1.3.0 |
| **Author** | Adam Geitgey |
| **Source** | https://github.com/ageitgey/face_recognition |
| **Licence** | MIT ⚠️ (widely reported; confirm on the upstream repository) |
| **Used in** | `Backend/detectors/cvit_detector.py`, `CVIT_DF/inference.py` |

Ships with `face_recognition_models`, which bundles pretrained dlib face
detection and landmark models. Some of dlib's upstream landmark models were
trained on datasets restricted to **non-commercial research use** — if this
project is ever used commercially, that must be checked.

### dlib

| | |
|---|---|
| **Work** | dlib 20.0.1 |
| **Author** | Davis E. King |
| **Source** | http://dlib.net/ · https://github.com/davisking/dlib |
| **Licence** | Boost Software License 1.0 (some bundled example files are CC0) |
| **Used in** | Via `face_recognition`; CUDA-accelerated CNN face detection when available |

---

## 3. Media download

### yt-dlp

| | |
|---|---|
| **Work** | yt-dlp 2026.8.19 |
| **Source** | https://github.com/yt-dlp/yt-dlp |
| **Licence** | The Unlicense (public domain). Release *binaries* additionally bundle ISC code from meriyah and MIT code from astring; the PyPI package used here is Unlicense-only |
| **Used in** | `Backend/utils/url_downloader.py` for `/analyze_url` |

> ⚠️ **Downloading third-party video has terms beyond the tool's licence.**
> yt-dlp being public domain says nothing about YouTube's or Instagram's Terms
> of Service, or about the copyright in the videos users submit. `/analyze_url`
> downloads and processes content the operator does not own. Keep it to
> academic evaluation, do not retain downloads (the current code deletes them
> after analysis), and do not redistribute anything it fetches.

### ffmpeg

| | |
|---|---|
| **Work** | ffmpeg 8.0.0 |
| **Source** | https://ffmpeg.org/ |
| **Licence** | LGPL-2.1-or-later; **GPL-2.0-or-later** for builds configured with `--enable-gpl` (common in conda and distro packages) |
| **Used in** | Audio extraction (moviepy/librosa) and yt-dlp stream merging |

Invoked as a separate executable, never linked into this project, so its
copyleft does not extend here. If ffmpeg is ever *bundled* into a distributed
artifact, check which build it is — the Docker image installs Debian's ffmpeg.

---

## 4. Core libraries

All under permissive licences, installed from `Backend/requirements.txt` /
`Backend/environment.yml`:

| Library | Licence | Role |
|---|---|---|
| PyTorch (`torch`, `torchvision`) | BSD-3-Clause | Model inference runtime |
| `timm` 0.6.5 (Ross Wightman) | Apache-2.0 | Backbone architectures for GenConViT — **version-locked**, newer timm breaks model loading |
| `transformers`, `huggingface-hub`, `tokenizers` | Apache-2.0 | Wav2Vec2 pipeline and model download |
| FastAPI, Starlette, Pydantic, Uvicorn | MIT | Web server |
| `opencv-python` | Apache-2.0 | Frame extraction, Haar cascade person check |
| NumPy, SciPy, scikit-learn | BSD-3-Clause | Numerics |
| `librosa`, `soundfile` | ISC / BSD-3-Clause | Audio loading and resampling |
| `moviepy` 1.0.3 | MIT | Audio extraction from video |
| Pillow | MIT-CMU | Image I/O |
| `python-dotenv` | BSD-3-Clause | `.env` loading |
| NVIDIA CUDA runtime wheels (`nvidia-*`) | NVIDIA Software Licence Agreement | GPU runtime — **proprietary, redistribution restricted** |

### Android client

| Library | Licence |
|---|---|
| AndroidX (`core-ktx`, `appcompat`, `activity-ktx`), Material Components | Apache-2.0 |
| OkHttp (Square) | Apache-2.0 |
| kotlinx-coroutines, Kotlin stdlib (JetBrains) | Apache-2.0 |
| `org.json` | JSON License ⚠️ (contains the "shall be used for Good, not Evil" clause; Debian and the FSF consider it non-free. Android ships `org.json` in the platform, so the explicit dependency may be removable) |

---

## 5. Datasets

Training and evaluation dataset licences are **not recorded** — this is an open
gap, not an omission of this file. See `HANDOVER_CHECKLIST.md` items 19.5, 22.1
and [docs/data/MEDIA.md](docs/data/MEDIA.md).

The sample clips in `CVIT_DF/test_videos/` and `CVIT_DF/input_video/` are of
unknown provenance and include real and deepfaked footage of identifiable public
figures. Deepfake research datasets (FaceForensics++, DFDC, Celeb-DF) are
typically **research-use-only and forbid redistribution**. Resolve this before
uploading those clips anywhere — `docs/data/MEDIA.md` has the specific questions.

---

## Reporting a problem with this file

If an attribution here is wrong, incomplete, or a licence has changed, open an
issue or correct it directly. Getting attribution right is a condition of the
licences above, not a formality.
