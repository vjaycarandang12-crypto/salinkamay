# SALINKAMAY Training Pipeline (Python)

This folder contains the **development-side** pipeline for SALINKAMAY:
dataset preparation and model training. It is completely separate from the
Flutter app -- nothing here ships to the device. The Flutter app only ever
consumes the final `.tflite` file and `labels.txt` that this pipeline
produces.

## Roadmap position

```
Dataset Collection ✅ (Flutter app)
    ↓
Image Preprocessing   <-- this milestone (Milestone 3.5.1)
    ↓
Dataset Split         (not yet implemented)
    ↓
CNN Training          (not yet implemented)
    ↓
Model Evaluation      (not yet implemented)
    ↓
TensorFlow Lite Export (not yet implemented)
    ↓
Flutter Integration    (not yet implemented)
```

## Setup

```bash
cd training
python -m venv venv
source venv/bin/activate  # or venv\Scripts\activate on Windows
pip install -r requirements.txt
```

## Milestone 3.5.1 -- Image Preprocessing

Reads the raw dataset captured by the app's Dataset Collector screen and
produces a cleaned, consistently-sized version of it.

### Getting your data into the pipeline

The raw dataset is collected on-device into public storage at
`Pictures/SALINKAMAY_DATASET/`. To preprocess it on your computer, copy that
folder onto your machine first, for example:

```bash
adb pull /storage/emulated/0/Pictures/SALINKAMAY_DATASET training/data/raw
```

Or point directly at wherever you've copied it using `--input` (see below).

### Running it

```bash
cd training
python preprocess_dataset.py
```

Optional flags:

```bash
python preprocess_dataset.py \
    --input  /path/to/SALINKAMAY_DATASET \
    --output data/processed \
    --labels ../labels.txt \
    --img-size 224
```

### What it does

1. Validates every class folder name in the raw dataset against
   `labels.txt`, flagging any folder that doesn't match a known label
   (catches typos early).
2. For each image: corrects EXIF orientation, converts to RGB, resizes to
   224x224 (bilinear interpolation).
3. Writes the result to `data/processed/<LABEL>/`, preserving filenames and
   the per-class folder structure. **The raw dataset is never modified.**
4. Writes `reports/preprocessing_report.json` summarizing what happened:
   per-class image counts, skipped/corrupt files, unrecognized folders, any
   known labels with zero collected images so far, and dataset-wide summary
   statistics (`total_images`, `total_classes`, `average_width`,
   `average_height`, `dataset_size_mb`). Width/height are measured on the
   original images after EXIF correction but before resizing, since every
   processed image is 224x224 by definition and wouldn't be informative.
5. Writes `reports/dataset_statistics.csv` -- a simple `Label,Image Count`
   table per class, sorted alphabetically, ready to drop straight into a
   thesis chapter for a dataset distribution chart or table without writing
   any extra scripts.

### Known, deliberate inconsistency (tracked for later)

The Dart-side `FrameProcessor` (used for live camera frames in the app)
currently resizes using nearest-neighbor interpolation for on-device speed,
while this Python pipeline uses bilinear interpolation for quality. This is a
minor train/inference mismatch that should be revisited at the **Flutter
Integration** milestone, once the real performance constraints of the
on-device model are known.

## Directory layout

```
training/
├── config.py                      # central paths & constants
├── preprocess_dataset.py          # CLI entry point (this milestone)
├── requirements.txt
├── preprocessing/
│   ├── image_ops.py                # single-image transforms
│   └── dataset_preprocessor.py     # dataset-level orchestration + report
├── data/
│   ├── raw/                        # put/sync your collected dataset here
│   └── processed/                  # output of this milestone
└── reports/
    ├── preprocessing_report.json   # generated after each run
    └── dataset_statistics.csv      # per-class Label,Image Count table
```
