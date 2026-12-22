# Media Files — Inventory and Storage Locations

**Status:** removed from git tracking in v1.1.0 (Dec 2026) and uploaded to Drive
on 22 Dec 2026 — **16 of the 19 video files**. Three exceeded the upload size
limit and must be added by hand (see [Not yet on Drive](#not-yet-on-drive)).
`frontend/received_data/` was deliberately **not** uploaded.

### Drive folders

| Folder | Contents | Link |
|---|---|---|
| **Project Handover (root)** | everything below | [open](https://drive.google.com/drive/folders/1Tt7QQQpz8dmBsBB1V1Ab23pP4NOcjtyX) |
| 01 — Test Videos | 9 of 10 labelled ground-truth clips | [open](https://drive.google.com/drive/folders/1W8lULYrVF9Eg3h13hRS_NoURfNdEFPta) |
| 02 — Demo Recordings | 1 of 2 screen recordings | [open](https://drive.google.com/drive/folders/17oD6pQtzbXjrPRwZnB-UCxw3waulcBzc) |
| 03 — **RESTRICTED** public-figure clips | 6 of 7 clips · **do not share** | [open](https://drive.google.com/drive/folders/1GqFwSeJzJOnxLXC1Ryd715_5KxUSuQHD) |

Folder 03 has permission inheritance **disabled** on purpose and carries a
`READ BEFORE SHARING` notice. It is storage, not clearance to redistribute —
the rights questions in section 1 are still unanswered.

Model weights are a **separate** Drive folder, unchanged:
<https://drive.google.com/drive/folders/1p3KVR46Gfp_3KVOChD4teS8buLBxTGRy>

### Not yet on Drive

Three files exceeded the 7 MB per-file limit of the upload route used. Add them
from the repository by hand:

```bash
git show ded1c9d:CVIT_DF/test_videos/real1.mp4   > real1.mp4    # 16 MB → folder 01
git show ded1c9d:CVIT_DF/overlay.mp4             > overlay.mp4  # 12 MB → folder 02
git show ded1c9d:CVIT_DF/input_video/PNB_df.mp4  > PNB_df.mp4   # 10 MB → folder 03
```

Around **86 MB across 49 files** used to be committed to this repository. In
v1.1.0 they were untracked with `git rm --cached` and added to `.gitignore`.
Three things follow from that:

- **The local copies were deleted on 22 Dec 2026** and later restored from git
  history. Untracking a file does not delete it, but someone subsequently
  removed `CVIT_DF/test_videos/`, `CVIT_DF/input_video/`, the two demo `.mp4`
  files and `frontend/received_data/` from the working tree. All except
  `received_data/` were restored byte-identical from commit `ded1c9d`.
  **`frontend/received_data/` was deliberately not restored** — see section 4.
- **Nothing was lost, because history was not rewritten.** Any of these files can
  be recovered at any time:
  ```bash
  git show ded1c9d:CVIT_DF/test_videos/real1.mp4 > real1.mp4
  # or restore a whole directory:
  git checkout ded1c9d -- CVIT_DF/test_videos   # then: git reset CVIT_DF/test_videos
  ```
- **A fresh clone will not have them in the working tree.** Get them from Drive
  (links below) or from history as above.
- **Git history was deliberately *not* rewritten.** The old blobs are still
  reachable in history, so cloning still transfers them. Rewriting history
  (`git filter-repo`, BFG) would break every existing clone and fork, and was
  judged not worth it for 86 MB. If the department ever needs a genuinely clean
  history, do it as a deliberate, announced operation — not as part of handover.

Related checklist items: **6.2** (no large binaries), **8.8** (anonymised sample
data), **19.5** (dataset licences), **22.3** (large files in shared storage).

---

## 1. `CVIT_DF/input_video/` — real / deepfake clips of public figures

⚠️ **Rights and provenance are NOT recorded for these files. See
[Usage rights](#usage-rights--must-be-resolved-before-redistribution) below —
this must be resolved before the folder is uploaded anywhere.**

Demo and evaluation pairs used with the standalone GenConViT scripts in
`CVIT_DF/`. Each subject has a `_real` and a `_df` (deepfake) clip so the two
can be run back to back to show the model separating them.

| File | Size | What it is | Drive link |
|---|---|---|---|
| `Barack_Obama_real.mp4` | 3.2 MB | Authentic footage of Barack Obama | [Drive](https://drive.google.com/file/d/1N0D65FhclTlHxbT77Q4ZiBM0qvWx_8N3/view) |
| `Barack_Obama_df.mp4` | 1.5 MB | Deepfake of Barack Obama — pairs with the above | [Drive](https://drive.google.com/file/d/1Qj2MwYilLBAnv1tZ5odIPQYPOzfNtleM/view) |
| `adani_real.mp4` | 1.1 MB | Authentic footage of Gautam Adani | [Drive](https://drive.google.com/file/d/1V20KtF0exKvpnAMDuzWlTADGJgEKVmUF/view) |
| `adani_df.mp4` | 1.0 MB | Deepfake of Gautam Adani — pairs with the above | [Drive](https://drive.google.com/file/d/1vvkM304tIvYXfxiyddSCp5yfbZMRGsVv/view) |
| `ambani_real.mp4` | 1.4 MB | Authentic footage of Mukesh Ambani | [Drive](https://drive.google.com/file/d/1f0M1D5WGaJEHfzYlihhxmTVNYJck3-8F/view) |
| `pnb_real.mp4` | 969 KB | Authentic clip, PNB (bank) subject — pairs with `PNB_df.mp4` | [Drive](https://drive.google.com/file/d/1HrDKWHTQaZY05QV2qXVH69-aKthexap-/view) |
| `PNB_df.mp4` | 10 MB | Deepfake clip, PNB (bank) subject. Largest file in the folder | **not uploaded** — 10 MB, over the upload limit |

**Subtotal: ~19 MB, 7 files.** Note `ambani_real.mp4` has no `_df` counterpart,
and `PNB_df.mp4` is capitalised while its `pnb_real.mp4` pair is not.

### Usage rights — must be resolved before redistribution

These clips show **real, identifiable public figures**, and some of them are
**synthetic media depicting those people saying or doing things they did not**.
That makes them more sensitive than ordinary test data, and none of the
following is currently on file:

| Question | Answer |
|---|---|
| Where did each clip come from? | **TODO** — original URL or dataset for every file |
| Is it from a public research dataset? | **TODO** — if from FaceForensics++, DFDC, Celeb-DF or similar, name the dataset and its licence |
| Who generated the `_df` clips? | **TODO** — was each made by this project or downloaded already-faked? |
| What licence or terms apply? | **TODO** — most deepfake research datasets are research-use-only and forbid redistribution |
| Is redistribution permitted at all? | **TODO** — answer this *before* uploading to any Drive folder |

Guidance for whoever resolves this:

- If a clip came from a research dataset under a research-use-only licence,
  **do not re-upload it**. Record the dataset name and the access procedure
  instead, so the next batch requests their own copy from the dataset authors.
- If a clip was scraped from YouTube or a news site, record the source URL and
  the date. Note that this is third-party copyright material retained under a
  fair-dealing / research argument, which does not extend to redistribution.
- If the deepfakes were generated by this project, say which tool and which
  source footage, and keep them clearly labelled as synthetic.
- Never present these clips outside an academic evaluation context without that
  labelling. Synthetic video of real public figures is exactly the harm this
  project exists to detect.

Record the answers in this file and in checklist item 19.5.

---

## 2. `CVIT_DF/test_videos/` — labelled ground-truth test set

Five real and five fake clips, used as the quick regression set for the
GenConViT detector: run `CVIT_DF/prediction.py` over the folder and all ten
should be classified correctly. The `real`/`df` filename prefix *is* the label.

| File | Size | Label | Drive link |
|---|---|---|---|
| `real1.mp4` | 16 MB | Real. Largest media file in the repo | **not uploaded** — 16 MB, over the upload limit |
| `real2.mp4` | 4.0 MB | Real | [Drive](https://drive.google.com/file/d/1NltCPv-YNJWvZsWUvSZEElydgPpFvKOi/view) |
| `real3.mp4` | 2.8 MB | Real | [Drive](https://drive.google.com/file/d/1Kj0_Fp0k5ld8u0GVY7oQBvAR4wnFQO5w/view) |
| `real4.mp4` | 2.9 MB | Real | [Drive](https://drive.google.com/file/d/1i6XVuD9pR03SlH9uNjYYoeR_ApAATMgC/view) |
| `real5.mp4` | 3.7 MB | Real | [Drive](https://drive.google.com/file/d/1IU18T_JK8YmWKXq_RdyN6T2hvoIJo9CV/view) |
| `df1.mp4` | 754 KB | Deepfake | [Drive](https://drive.google.com/file/d/1gE_J1iNaWnlJaB_mhYXN3Jc2fIdFcmUX/view) |
| `df2.mp4` | 6.3 MB | Deepfake | [Drive](https://drive.google.com/file/d/1H2RBCZVvHRKtSasjoZl8qz2Y_PUV9ici/view) |
| `df3.mp4` | 2.4 MB | Deepfake | [Drive](https://drive.google.com/file/d/1cy506Df_mGrrx-hikFkcy1PL3fGk17Qe/view) |
| `df4.mp4` | 4.5 MB | Deepfake | [Drive](https://drive.google.com/file/d/1Hu-Btp4PR_agrmZt7ZlRSm4kw-UIMd3Q/view) |
| `df5.mp4` | 2.3 MB | Deepfake | [Drive](https://drive.google.com/file/d/1II85DfP42cuLu7zKOrPEi-LyYhempseJ/view) |

**Subtotal: ~45 MB, 10 files.** Source dataset and licence: **TODO** (same
questions as section 1 — these are very likely FaceForensics++ or Celeb-DF
samples, which would make them research-use-only).

This is the most valuable folder for the next batch: it is the only labelled
test data in the repo. Prioritise getting it onto Drive, or replacing it with a
documented procedure for fetching equivalent samples from the source dataset.

---

## 3. `CVIT_DF/*.mp4` — demo recordings

Screen recordings of the system in use, roughly two minutes each. These are
*probably* older demo captures from the first batch (Feb–May 2026), but that is
not confirmed.

| File | Size | What it is | Drive link |
|---|---|---|---|
| `overlay.mp4` | 12 MB | Screen recording of the Android floating-overlay mode running live analysis | **not uploaded** — 12 MB, over the upload limit |
| `upload.mp4` | 6.7 MB | Screen recording of the file-upload analysis flow | [Drive](https://drive.google.com/file/d/1uRQGMBj7jaF0WMpXVK6AGakVTaRLvvK8/view) |

**Subtotal: ~19 MB, 2 files.**

> **Checklist item 14.3 (mandatory demo video) is not satisfied by these.** They
> are undated clips of unverified provenance, not an end-to-end walkthrough of
> the current system. Watch them, confirm what they show and when they were
> made, then either promote one or record a fresh demo. The demo video currently
> linked from the README is a separate recording — see README › Demo.

---

## 4. `frontend/received_data/` — Android debug captures ⚠️

**Do not upload these to Drive. Review them, then delete the local copies.**

30 files: 15 JPEG screen-capture frames (`frames/frame_0001.jpg` … `frame_0015.jpg`,
~92–100 KB each) and 15 WAV audio chunks (`audio/audio_0001.wav` … `audio_0015.wav`,
~36–48 KB each). **Subtotal: ~2 MB, 30 files.**

These are *not* sample data. They are the raw output of one debugging session —
whatever the Android app captured off a phone screen and microphone at the time,
written to disk so the payload format could be inspected. They were committed by
accident.

Checklist item 8.8 requires sample data to be anonymised. Because these are
screen *and microphone* captures from a real device, they may contain:

- whatever app was open on the phone — messages, email, notifications, accounts
- faces of whoever was being filmed, including team members or bystanders
- audible speech from the room

Required action, in order:

1. **Look at all 15 frames and listen to all 15 audio clips.** Do not skip this.
2. If anything personal is present, **delete the local copies outright**:
   ```bash
   rm -rf frontend/received_data/
   ```
3. If they are genuinely innocuous (a test pattern, a sample video playing), they
   are still debug output of no lasting value — delete them anyway.
4. Either way, record in checklist item 8.8 that the review happened, who did it,
   and what was found.

The directory is now gitignored, so it will not come back. The old copies remain
in git history (history was not rewritten) — if the review finds genuinely
personal data in them, escalate to the guide, because *that* is the case where a
history rewrite is justified.

---

## Summary

| Folder | Files | Size | Destination | Action |
|---|---|---|---|---|
| `CVIT_DF/input_video/` | 7 | ~19 MB | Drive — **only if rights permit** | Resolve provenance first |
| `CVIT_DF/test_videos/` | 10 | ~45 MB | Drive | Upload; record source dataset |
| `CVIT_DF/*.mp4` | 2 | ~19 MB | Drive | Confirm what they are, then upload |
| `frontend/received_data/` | 30 | ~2 MB | **Nowhere** | Review for personal data, then delete |
| **Total** | **49** | **~86 MB** | | |

### How to restore the media after cloning

Once the Drive links are filled in:

```bash
# from the repo root, after a fresh clone
pip install gdown
mkdir -p CVIT_DF/test_videos
gdown --folder "https://drive.google.com/drive/folders/1W8lULYrVF9Eg3h13hRS_NoURfNdEFPta" \
      -O CVIT_DF/test_videos

# or straight from git history, which has all 49 files and needs no network:
git checkout ded1c9d -- CVIT_DF/test_videos CVIT_DF/input_video
git reset CVIT_DF/test_videos CVIT_DF/input_video   # keep them untracked
```

The backend does not need any of this to run — only the model weights in
`Backend/weight/` are required (`./scripts/setup.sh` fetches those). These media
files are needed only to re-run the standalone `CVIT_DF/` evaluation scripts.

### Still to do (owner: outgoing team)

- [x] ~~Upload sections 1–3 to Drive~~ — done 22 Dec 2026, **16 of 19 files**
- [ ] Add the three oversized files to Drive by hand (commands above)
- [ ] **Record the source and usage rights of every clip in section 1** (checklist 19.5) — blocks any sharing of folder 03
- [ ] Identify the source dataset and licence for section 2
- [ ] Confirm what the section 3 demo recordings show and when they were made
- [x] ~~Delete `frontend/received_data/`~~ — removed from the working tree 22 Dec 2026. **The review for personal data was never recorded** (checklist 8.8); copies remain in git history
- [ ] Move all Drive folders from the personal account (hbeer918@gmail.com) to a department-owned account (checklist 15.1.5) — including the separate weights folder
