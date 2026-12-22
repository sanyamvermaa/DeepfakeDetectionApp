"""
Configuration module for deepfake detection system.

Secrets and per-machine settings are read from the environment. A `.env` file
at the repository root (one level above Backend/) is loaded automatically if
python-dotenv is installed; real environment variables always win over it.
Copy .env.example to .env to get started — see scripts/setup.sh.
"""

import os
from pathlib import Path

# ─── Load .env from the repository root ──────────────────────────────
# Backend/config.py → Backend/ → repo root
_REPO_ROOT = Path(__file__).resolve().parent.parent
_ENV_FILE = _REPO_ROOT / ".env"

try:
    from dotenv import load_dotenv
except ImportError:  # python-dotenv not installed — fall back to real env vars
    load_dotenv = None
else:
    # override=False: a variable already exported in the shell beats the file.
    load_dotenv(dotenv_path=_ENV_FILE, override=False)


def _env_bool(name: str, default: bool = False) -> bool:
    """Read a boolean environment variable.

    Accepts 1/true/yes/on and 0/false/no/off, case-insensitively. Anything
    unrecognised (including an empty value) falls back to `default`.
    """
    raw = os.environ.get(name)
    if raw is None:
        return default
    raw = raw.strip().lower()
    if raw in ("1", "true", "yes", "on"):
        return True
    if raw in ("0", "false", "no", "off"):
        return False
    return default


class Config:
    """Central configuration for the deepfake detection system."""
    
    # ─── Video Model (GenConViT) ─────────────────────────────────
    
    # GenConViT (CVIT) Configuration
    CVIT_NET = 'genconvit'                         # 'genconvit' (both ED+VAE), 'ed', or 'vae'
    CVIT_ED_WEIGHT = 'genconvit_ed_inference'      # ED weight filename (without .pth)
    CVIT_VAE_WEIGHT = 'genconvit_vae_inference'    # VAE weight filename (without .pth)
    CVIT_FP16 = False                              # Use half precision (faster on GPU)
    
    # Gemini API Configuration (optional, disabled by default)
    # Both are read from the environment / .env — never hard-code a key here.
    GEMINI_API_KEY = os.environ.get("GEMINI_API_KEY", "")
    GEMINI_MODEL = "gemini-2.5-flash"
    GEMINI_FRAMES = 7
    USE_GEMINI = _env_bool("USE_GEMINI", False)
    
    # Audio Model — Wav2Vec2 deepfake voice detector
    AUDIO_MODEL = "garystafford/wav2vec2-deepfake-voice-detector"
    
    # Video processing parameters
    NUM_FRAMES_TO_EXTRACT = 10  # Extract more frames for better accuracy
    MIN_FRAMES_REQUIRED = 3     # Minimum frames needed for valid analysis
    
    # Fusion strategy selection
    # Options: 'security_first', 'weighted', 'max', 'adaptive', 'rl_adaptive', 'advanced_rl'
    FUSION_MODE = 'security_first'  # Use security-first fusion (RL disabled for final decision)
    
    # Fusion weights — GenConViT is primary, audio is supplementary
    VIDEO_WEIGHT = 0.95  # GenConViT video model (primary)
    AUDIO_WEIGHT = 0.05  # HuggingFace audio model (secondary)
    
    # RL Configuration (simple gradient-based RL - no external libraries)
    RL_LEARNING_RATE = 0.05  # How fast to adapt weights (5% per feedback)
    RL_LOAD_PREVIOUS = True  # Load previously learned weights on startup
    
    # Advanced RL Configuration (neural network-based - not used currently)
    ADVANCED_RL_ALGORITHM = 'PPO'  # 'PPO' or 'DQN'
    ADVANCED_RL_LEARNING_RATE = 0.0003  # Neural network learning rate
    ADVANCED_RL_TRAIN_STEPS = 1000  # Training steps per feedback batch
    
    # Security settings
    MISMATCH_THRESHOLD = 0.3  # Threshold for detecting modality disagreement
    
    # Thresholds
    FAKE_THRESHOLD = 0.5      # Above this is considered fake
    SUSPICIOUS_THRESHOLD_LOW = 0.45  # Probabilities between these thresholds
    SUSPICIOUS_THRESHOLD_HIGH = 0.55 # are labeled as 'Suspicious'
    HIGH_CONFIDENCE_THRESHOLD = 0.75  # High confidence threshold
    
    # Temporary file settings
    TEMP_AUDIO_PATH = "temp_audio.wav"

    # ─── Runtime state file locations ─────────────────────────────
    # Relative paths resolve against the working directory (Backend/), which is
    # the historical behaviour and what a native run still gets. They are
    # env-overridable so a container can point them at a mounted directory:
    # bind-mounting a single file that does not yet exist makes Docker create a
    # DIRECTORY at that path, after which writing the file fails. See
    # docker-compose.yml, which sets FEEDBACK_DATA_PATH into a named volume.
    FEEDBACK_DATA_PATH = os.environ.get("FEEDBACK_DATA_PATH", "feedback_data.jsonl")
    RL_WEIGHTS_PATH = os.environ.get("RL_WEIGHTS_PATH", "rl_weights.json")

    # ─── URL-based Analysis (YouTube / Instagram links) ───────────
    ALLOWED_URL_HOSTS = [
        "youtube.com", "www.youtube.com", "m.youtube.com", "youtu.be",
        "instagram.com", "www.instagram.com",
    ]
    MAX_URL_VIDEO_DURATION_SEC = 600     # Reject videos longer than 10 minutes
    MAX_URL_VIDEO_FILESIZE_MB = 200      # Hard filesize backstop
    # No need for HD — frames get downsampled anyway. Modern YouTube mostly serves
    # separate video/audio streams, so prefer bestvideo+bestaudio (merged via ffmpeg)
    # and fall back to a single pre-merged format if that's all that's available.
    URL_DOWNLOAD_FORMAT = "bestvideo[height<=480]+bestaudio/best[height<=480]/best"
    URL_DOWNLOAD_TIMEOUT_SEC = 120       # Max time to wait for the download itself
    JOB_RESULT_TTL_SEC = 1800            # How long a finished job stays queryable (30 min)

    # Logging
    VERBOSE = True
    
    @classmethod
    def validate(cls):
        """Validate configuration consistency."""
        assert abs(cls.VIDEO_WEIGHT + cls.AUDIO_WEIGHT - 1.0) < 0.001, \
            "Weights must sum to 1.0"
        assert 0 < cls.FAKE_THRESHOLD < 1, "Threshold must be between 0 and 1"
        assert cls.FUSION_MODE in ['security_first', 'weighted', 'max', 'adaptive', 'rl_adaptive', 'advanced_rl'], \
            "Invalid fusion mode"
        assert not (cls.USE_GEMINI and not cls.GEMINI_API_KEY), \
            "USE_GEMINI=true but GEMINI_API_KEY is empty — set it in .env"

    @classmethod
    def env_file_loaded(cls):
        """Report where configuration came from (used by scripts/setup.sh --check)."""
        return {
            "env_file": str(_ENV_FILE),
            "env_file_exists": _ENV_FILE.is_file(),
            "dotenv_installed": load_dotenv is not None,
            "gemini_key_set": bool(cls.GEMINI_API_KEY),
            "use_gemini": cls.USE_GEMINI,
        }
