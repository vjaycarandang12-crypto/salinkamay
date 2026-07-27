"""
Central configuration for the SALINKAMAY training pipeline.

Keeping every path and tunable constant in one place means later milestones
(Dataset Split, CNN Training, Evaluation, TFLite Export) can all import from
here instead of re-declaring the same values, which keeps the pipeline
consistent end-to-end.
"""

from pathlib import Path

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

# Root of the training pipeline (this file's directory).
TRAINING_ROOT = Path(__file__).resolve().parent

# Default location of the RAW dataset collected by the Flutter app's
# Dataset Collector screen. On a real device this data lives in public
# storage (Pictures/SALINKAMAY_DATASET). For the Python pipeline, copy or
# sync that folder to this location (e.g. via `adb pull` or a cable
# transfer), or override with --input on the CLI.
RAW_DATASET_DIR = TRAINING_ROOT / "data" / "raw"

# Where preprocessed images are written. Mirrors the class-folder structure
# of the raw dataset. Never overlaps with RAW_DATASET_DIR so the original
# captures are never at risk of being modified or deleted.
PROCESSED_DATASET_DIR = TRAINING_ROOT / "data" / "processed"

# Canonical label list. Lives at the project root as `labels.txt`.
# Path is centralized here so it only needs to be updated in one place if
# the file is ever renamed/moved.
LABELS_FILE = TRAINING_ROOT.parent / "labels.txt"

# Where generated reports (JSON summaries of each pipeline run) are saved.
REPORTS_DIR = TRAINING_ROOT / "reports"

# ---------------------------------------------------------------------------
# Image preprocessing constants
# ---------------------------------------------------------------------------

# Target spatial size for the model input. Matches the 224x224 target already
# used by the Dart-side FrameProcessor for live camera frames, so training
# and inference operate on the same input resolution.
IMG_SIZE = 224

# Output image format for processed files. PNG is lossless, which avoids
# introducing additional JPEG compression artifacts on top of whatever the
# original camera capture already applied.
OUTPUT_FORMAT = "PNG"

# File extensions treated as valid input images. Matched case-insensitively.
# Note: files in the raw dataset may carry a ".png" extension but actually
# contain JPEG-encoded bytes (a quirk of how the Dataset Collector screen
# currently saves captures). Pillow detects format from file content, not
# extension, so this does not cause read failures.
VALID_INPUT_EXTENSIONS = {".png", ".jpg", ".jpeg"}
