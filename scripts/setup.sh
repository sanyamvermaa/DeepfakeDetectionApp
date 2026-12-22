#!/usr/bin/env bash
#
# setup.sh — one-shot setup for the DeepFake Detection System (Linux / macOS).
#
# Works from a fresh clone:
#     git clone https://github.com/sanyamvermaa/DeepfakeDetectionApp.git
#     cd DeepfakeDetectionApp
#     ./scripts/setup.sh
#
# Steps:
#   1. check for conda (or python3.10 as a fallback)
#   2. create/update the `deepfake` conda env from Backend/environment.yml
#      (falls back to a venv + Backend/requirements.txt if conda is missing)
#   3. copy .env.example to .env if .env does not exist
#   4. download the GenConViT weights into Backend/weight/ with gdown
#   5. print the commands to start and test the server
#
# Usage:
#     ./scripts/setup.sh            full setup
#     ./scripts/setup.sh --check    verify environment, weights and .env only
#     ./scripts/setup.sh --help
#
set -euo pipefail

# ─── Constants ───────────────────────────────────────────────────────────────
readonly ENV_NAME="deepfake"
readonly PY_FALLBACK="python3.10"
readonly WEIGHTS_URL="https://drive.google.com/drive/folders/1p3KVR46Gfp_3KVOChD4teS8buLBxTGRy"
readonly REQUIRED_WEIGHTS=(
    "genconvit_ed_inference.pth"
    "genconvit_vae_inference.pth"
)

# Repo root = parent of the directory holding this script.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly REPO_ROOT="${SCRIPT_DIR%/*}"
readonly WEIGHT_DIR="${REPO_ROOT}/Backend/weight"
readonly ENV_YML="${REPO_ROOT}/Backend/environment.yml"
readonly REQ_TXT="${REPO_ROOT}/Backend/requirements.txt"
readonly VENV_DIR="${REPO_ROOT}/.venv"

CHECK_ONLY=0
FAILURES=0

# ─── Output helpers ──────────────────────────────────────────────────────────
if [[ -t 1 ]] && command -v tput >/dev/null 2>&1 && [[ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]]; then
    C_RESET="$(tput sgr0)"; C_RED="$(tput setaf 1)"; C_GREEN="$(tput setaf 2)"
    C_YELLOW="$(tput setaf 3)"; C_BLUE="$(tput setaf 4)"; C_BOLD="$(tput bold)"
else
    C_RESET=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_BOLD=""
fi

step()  { printf '\n%s==> %s%s\n' "${C_BOLD}${C_BLUE}" "$*" "${C_RESET}"; }
ok()    { printf '    %s[ ok ]%s %s\n'   "${C_GREEN}"  "${C_RESET}" "$*"; }
warn()  { printf '    %s[warn]%s %s\n'   "${C_YELLOW}" "${C_RESET}" "$*"; }
fail()  { printf '    %s[fail]%s %s\n'   "${C_RED}"    "${C_RESET}" "$*"; FAILURES=$((FAILURES + 1)); }
info()  { printf '    %s\n' "$*"; }
die()   { printf '\n%sERROR:%s %s\n\n' "${C_RED}${C_BOLD}" "${C_RESET}" "$*" >&2; exit 1; }

usage() {
    sed -n '3,22p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit 0
}

# ─── Argument parsing ────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
    case "$1" in
        --check|-c) CHECK_ONLY=1; shift ;;
        --help|-h)  usage ;;
        *)          die "Unknown option: $1 (try --help)" ;;
    esac
done

# ─── Locate conda, if present ────────────────────────────────────────────────
# `conda` is often a shell function that is not exported to scripts, so look
# for the executable directly and source conda.sh to make `conda activate` work.
CONDA_BIN=""
find_conda() {
    if command -v conda >/dev/null 2>&1; then
        CONDA_BIN="$(command -v conda)"
        return 0
    fi
    local guess
    for guess in \
        "${CONDA_EXE:-}" \
        "$HOME/miniconda3/bin/conda" \
        "$HOME/anaconda3/bin/conda" \
        "$HOME/miniforge3/bin/conda" \
        "$HOME/mambaforge/bin/conda" \
        "/opt/conda/bin/conda" \
        "/opt/homebrew/Caskroom/miniconda/base/bin/conda" \
        "/usr/local/Caskroom/miniconda/base/bin/conda"
    do
        if [[ -n "$guess" && -x "$guess" ]]; then
            CONDA_BIN="$guess"
            return 0
        fi
    done
    return 1
}

conda_env_exists() {
    [[ -n "$CONDA_BIN" ]] && "$CONDA_BIN" env list 2>/dev/null \
        | awk '{print $1}' | grep -qx "$ENV_NAME"
}

# Path to the python interpreter the project should use, whichever route we took.
project_python() {
    if conda_env_exists; then
        local prefix
        prefix="$("$CONDA_BIN" env list --json 2>/dev/null \
            | tr -d ' ",' | grep -E "/envs/${ENV_NAME}\$" | head -1)"
        if [[ -n "$prefix" && -x "${prefix}/bin/python" ]]; then
            printf '%s' "${prefix}/bin/python"
            return 0
        fi
    fi
    if [[ -x "${VENV_DIR}/bin/python" ]]; then
        printf '%s' "${VENV_DIR}/bin/python"
        return 0
    fi
    return 1
}

# ═══════════════════════════════════════════════════════════════════════════
#   a) Check for conda (or python3.10)
# ═══════════════════════════════════════════════════════════════════════════
check_prereqs() {
    step "Step 1/5 — checking prerequisites"

    if find_conda; then
        ok "conda found: ${CONDA_BIN} ($("$CONDA_BIN" --version 2>/dev/null))"
    else
        warn "conda not found — will fall back to ${PY_FALLBACK} + pip"
        info "Install Miniconda for the smoothest setup (dlib/face_recognition/ffmpeg"
        info "are much easier via conda): https://docs.conda.io/projects/miniconda/"

        if command -v "$PY_FALLBACK" >/dev/null 2>&1; then
            ok "${PY_FALLBACK} found: $("$PY_FALLBACK" --version 2>&1)"
        elif command -v python3 >/dev/null 2>&1 \
             && python3 -c 'import sys; sys.exit(0 if sys.version_info[:2] == (3, 10) else 1)' 2>/dev/null; then
            ok "python3 is 3.10: $(python3 --version 2>&1)"
        else
            if [[ $CHECK_ONLY -eq 1 ]]; then
                fail "Neither conda nor ${PY_FALLBACK} is installed."
                return 0
            fi
            die "Neither conda nor ${PY_FALLBACK} is installed.
       Install one of:
         - Miniconda (recommended): https://docs.conda.io/projects/miniconda/
         - Python 3.10:             https://www.python.org/downloads/
       The project needs Python 3.10 exactly — timm 0.6.5 and torch 2.5.1
       are pinned against it."
        fi
    fi

    # git is needed for nothing here, but ffmpeg matters at runtime.
    if command -v ffmpeg >/dev/null 2>&1; then
        ok "ffmpeg found: $(ffmpeg -version 2>/dev/null | head -1 | cut -c1-40)"
    else
        warn "ffmpeg not on PATH — conda env provides its own; a pip-only install needs"
        info "it for audio extraction and yt-dlp merging (apt install ffmpeg / brew install ffmpeg)"
    fi
}

# ═══════════════════════════════════════════════════════════════════════════
#   b) Create or update the environment
# ═══════════════════════════════════════════════════════════════════════════
setup_environment() {
    step "Step 2/5 — Python environment"

    [[ -f "$ENV_YML" ]] || die "Missing ${ENV_YML} — is this a complete clone?"

    if [[ -n "$CONDA_BIN" ]]; then
        if conda_env_exists; then
            info "conda env '${ENV_NAME}' exists — updating from environment.yml"
            "$CONDA_BIN" env update --name "$ENV_NAME" --file "$ENV_YML" --prune \
                || die "conda env update failed. Try: conda env remove -n ${ENV_NAME} && rerun this script"
            ok "conda env '${ENV_NAME}' updated"
        else
            info "Creating conda env '${ENV_NAME}' from environment.yml (this takes a while)"
            "$CONDA_BIN" env create --name "$ENV_NAME" --file "$ENV_YML" \
                || die "conda env create failed.
       environment.yml pins Linux + CUDA 12.1 builds. On macOS or Windows some
       packages will not resolve — use Docker instead (see README › Quick Start)
       or rerun with conda uninstalled to take the pip fallback."
            ok "conda env '${ENV_NAME}' created"
        fi
        info "Activate it with: conda activate ${ENV_NAME}"
    else
        info "No conda — creating a venv at .venv and installing Backend/requirements.txt"
        [[ -f "$REQ_TXT" ]] || die "Missing ${REQ_TXT}"

        local py="$PY_FALLBACK"
        command -v "$py" >/dev/null 2>&1 || py="python3"

        if [[ ! -d "$VENV_DIR" ]]; then
            "$py" -m venv "$VENV_DIR" || die "Failed to create venv at ${VENV_DIR}"
            ok "venv created at .venv"
        else
            ok "venv already exists at .venv"
        fi

        "${VENV_DIR}/bin/python" -m pip install --upgrade pip >/dev/null
        info "Installing requirements (torch wheels are large — be patient)"
        if ! "${VENV_DIR}/bin/python" -m pip install -r "$REQ_TXT"; then
            warn "pip install failed. The most likely causes:"
            info "  - torch==2.5.1+cu121 needs the PyTorch index:"
            info "      ${VENV_DIR}/bin/pip install torch==2.5.1+cu121 torchvision==0.20.1+cu121 \\"
            info "          --index-url https://download.pytorch.org/whl/cu121"
            info "  - on a CPU-only or Apple Silicon machine, use the plain CPU build:"
            info "      ${VENV_DIR}/bin/pip install torch==2.5.1 torchvision==0.20.1"
            info "  - dlib/face_recognition need cmake + a C++ toolchain via pip;"
            info "    conda is strongly preferred for those."
            die "Environment setup incomplete — see the hints above."
        fi
        ok "requirements installed into .venv"
        info "Activate it with: source .venv/bin/activate"
    fi
}

# ═══════════════════════════════════════════════════════════════════════════
#   c) .env
# ═══════════════════════════════════════════════════════════════════════════
setup_env_file() {
    step "Step 3/5 — .env configuration file"

    local example="${REPO_ROOT}/.env.example"
    local target="${REPO_ROOT}/.env"

    [[ -f "$example" ]] || die "Missing ${example}"

    if [[ -f "$target" ]]; then
        ok ".env already exists — left untouched"
    else
        cp "$example" "$target"
        ok "Created .env from .env.example"
        info "Edit it to add GEMINI_API_KEY if you want watermark detection."
        info ".env is gitignored — never commit it."
    fi
}

# ═══════════════════════════════════════════════════════════════════════════
#   d) Model weights
# ═══════════════════════════════════════════════════════════════════════════
download_weights() {
    step "Step 4/5 — GenConViT model weights"

    mkdir -p "$WEIGHT_DIR"

    local missing=()
    local w
    for w in "${REQUIRED_WEIGHTS[@]}"; do
        if [[ -s "${WEIGHT_DIR}/${w}" ]]; then
            ok "${w} already present ($(du -h "${WEIGHT_DIR}/${w}" | cut -f1)) — skipping"
        else
            missing+=("$w")
        fi
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        ok "All weights present — nothing to download"
        return 0
    fi

    info "Missing: ${missing[*]}"

    # gdown may live inside the env we just made rather than on PATH.
    local gdown_cmd=""
    local py
    if py="$(project_python)"; then
        if "$py" -c 'import gdown' 2>/dev/null; then
            gdown_cmd="$py -m gdown"
        else
            info "Installing gdown into the project environment"
            "$py" -m pip install --quiet gdown >/dev/null 2>&1 \
                && gdown_cmd="$py -m gdown"
        fi
    fi
    if [[ -z "$gdown_cmd" ]] && command -v gdown >/dev/null 2>&1; then
        gdown_cmd="gdown"
    fi

    if [[ -z "$gdown_cmd" ]]; then
        warn "gdown is not available and could not be installed."
        info "Download the weights by hand into Backend/weight/ :"
        info "  ${WEIGHTS_URL}"
        info "Then rerun: ./scripts/setup.sh --check"
        fail "Weights not downloaded (gdown unavailable)"
        return 0
    fi

    info "Downloading the weights folder with gdown (~3 GB — this is the slow part)"
    info "Source: ${WEIGHTS_URL}"
    if ! ( cd "$WEIGHT_DIR" && $gdown_cmd --folder "$WEIGHTS_URL" --remaining-ok --continue -O . ); then
        warn "gdown failed. Google Drive rate-limits large folder downloads."
        info "Download them by hand into Backend/weight/ :"
        info "  ${WEIGHTS_URL}"
        fail "Weight download failed"
        return 0
    fi

    # gdown --folder may nest the files one directory deep; flatten if so.
    local found
    for w in "${REQUIRED_WEIGHTS[@]}"; do
        if [[ ! -s "${WEIGHT_DIR}/${w}" ]]; then
            found="$(find "$WEIGHT_DIR" -mindepth 2 -name "$w" -print -quit 2>/dev/null || true)"
            if [[ -n "$found" ]]; then
                mv "$found" "${WEIGHT_DIR}/${w}"
                info "Moved ${w} up into Backend/weight/"
            fi
        fi
    done

    verify_weights
}

verify_weights() {
    local w all_ok=1
    for w in "${REQUIRED_WEIGHTS[@]}"; do
        if [[ -s "${WEIGHT_DIR}/${w}" ]]; then
            ok "${w} present ($(du -h "${WEIGHT_DIR}/${w}" | cut -f1))"
        else
            fail "${w} is MISSING from Backend/weight/"
            all_ok=0
        fi
    done
    if [[ $all_ok -eq 0 ]]; then
        info "Get them from: ${WEIGHTS_URL}"
    fi
    return 0
}

# ═══════════════════════════════════════════════════════════════════════════
#   e) Closing instructions
# ═══════════════════════════════════════════════════════════════════════════
print_next_steps() {
    step "Step 5/5 — how to run it"

    local activate
    if [[ -n "$CONDA_BIN" ]]; then
        activate="conda activate ${ENV_NAME}"
    else
        activate="source .venv/bin/activate"
    fi

    cat <<EOF

${C_BOLD}Start the server${C_RESET}

    ${activate}
    cd ${REPO_ROOT}/Backend
    python server.py

  or, equivalently:

    ${activate}
    cd ${REPO_ROOT}/Backend
    uvicorn server:app --host 0.0.0.0 --port 7860 --workers 1

  Always --workers 1: the GPU model is not multiprocess-safe.
  First start downloads the Wav2Vec2 audio model from HuggingFace (~360 MB)
  and loads ~3 GB of GenConViT weights, so give it a minute.

${C_BOLD}Test it${C_RESET} (in a second terminal)

    curl http://localhost:7860/health

  Expected:

    {"status":"ok","models_loaded":true,...}

  Interactive API docs: http://localhost:7860/docs

${C_BOLD}Re-verify this setup at any time${C_RESET}

    ./scripts/setup.sh --check

EOF
}

# ═══════════════════════════════════════════════════════════════════════════
#   --check
# ═══════════════════════════════════════════════════════════════════════════
run_check() {
    printf '%s\n' "${C_BOLD}DeepFake Detection — environment check${C_RESET}"
    info "Repo root: ${REPO_ROOT}"

    check_prereqs

    step "Checking the Python environment"
    if [[ -n "$CONDA_BIN" ]] && conda_env_exists; then
        ok "conda env '${ENV_NAME}' exists"
    elif [[ -x "${VENV_DIR}/bin/python" ]]; then
        ok "venv exists at .venv"
    else
        fail "No '${ENV_NAME}' conda env and no .venv — run ./scripts/setup.sh"
    fi

    local py=""
    py="$(project_python || true)"
    if [[ -n "$py" ]]; then
        info "Interpreter: ${py} ($("$py" --version 2>&1))"
        local mod
        for mod in fastapi uvicorn torch timm transformers cv2 librosa dotenv yt_dlp face_recognition; do
            if "$py" -c "import ${mod}" 2>/dev/null; then
                ok "import ${mod}"
            else
                fail "import ${mod} — not installed in the project environment"
            fi
        done
    else
        warn "No project interpreter found; skipping import checks"
    fi

    step "Checking model weights"
    verify_weights

    step "Checking .env"
    if [[ -f "${REPO_ROOT}/.env" ]]; then
        ok ".env exists at ${REPO_ROOT}/.env"
        if [[ -n "$py" ]]; then
            if "$py" - <<PYCHECK
import sys
sys.path.insert(0, "${REPO_ROOT}/Backend")
from config import Config
i = Config.env_file_loaded()
print("    [ ok ] config.py read .env (python-dotenv installed: %s, Gemini key set: %s, USE_GEMINI: %s)"
      % (i["dotenv_installed"], i["gemini_key_set"], i["use_gemini"]))
Config.validate()
print("    [ ok ] Config.validate() passed")
PYCHECK
            then
                :
            else
                fail "Backend/config.py could not be imported or validated"
            fi
        else
            warn "No project interpreter — skipping the config.py import check"
        fi
    else
        fail ".env is missing — run ./scripts/setup.sh or: cp .env.example .env"
    fi

    printf '\n'
    if [[ $FAILURES -eq 0 ]]; then
        printf '%sAll checks passed.%s The project is ready to run.\n\n' "${C_GREEN}${C_BOLD}" "${C_RESET}"
        return 0
    fi
    printf '%s%d check(s) failed.%s See the [fail] lines above.\n\n' "${C_RED}${C_BOLD}" "$FAILURES" "${C_RESET}"
    return 1
}

# ═══════════════════════════════════════════════════════════════════════════
#   main
# ═══════════════════════════════════════════════════════════════════════════
main() {
    if [[ $CHECK_ONLY -eq 1 ]]; then
        find_conda || true
        run_check
        return $?
    fi

    printf '%s\n' "${C_BOLD}DeepFake Detection — setup${C_RESET}"
    info "Repo root: ${REPO_ROOT}"

    check_prereqs
    setup_environment
    setup_env_file
    download_weights
    print_next_steps

    if [[ $FAILURES -gt 0 ]]; then
        printf '%sSetup finished with %d warning(s)%s — see the [fail] lines above.\n\n' \
            "${C_YELLOW}${C_BOLD}" "$FAILURES" "${C_RESET}"
        return 1
    fi
    printf '%sSetup complete.%s\n\n' "${C_GREEN}${C_BOLD}" "${C_RESET}"
    return 0
}

main
