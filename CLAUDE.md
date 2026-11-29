# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

SALINKAMAY: a Flutter app (Android-only in practice) that translates Filipino Sign Language (FSL) from the camera into text, plus a Text-to-FSL screen and an in-app dataset collector. The repo also holds the Python training pipeline that produces the TFLite models the app ships.

## Commands

Flutter (run from repo root):

```powershell
flutter pub get
flutter run                        # needs an Android device/emulator; camera + ML only work on Android
flutter build apk
flutter analyze
flutter test                       # only test/widget_test.dart (default template)
flutter test test/widget_test.dart --plain-name "<test name>"
```

Python training scripts (repo root; need tensorflow, numpy, pandas, scikit-learn, scipy). Several hard-code `C:\Salinkamay2Copy\...` paths; others use paths relative to the repo root, so run them from there.

Retrain and deploy, in this order (one command per line; Windows PowerShell 5.1 has no `&&`):

```powershell
# 1. Static model -> static_model.tflite + labels.txt
python train_static.py

# 2. Clip model: DO NOT run prep_clips.py, train_clip_nn.py or export_clip.py until the
#    label mismatch is fixed. The deployed clip_model.tflite (28 labels) came from
#    train_clip.py; those three scripts produce a model whose labels don't match it.

# 3. Copy models + labels to where the native code loads them
Copy-Item static_model.tflite, labels.txt, clip_model.tflite, clip_labels.txt android/app/src/main/assets/ -Force
```

**Warning:** `export_clip.py` hard-codes the clip label list (`["INGATKA", "J", "SALAMAT", "TAPOSNA", "Z", "ñ"]`) instead of reading it from `clips.npz`, and that list currently doesn't match. `train_clip_nn.py` assigns output indices from `sorted(set(y))` over the 37 labels that `prep_clips.py` produces, so the 6-label list written to `clip_labels.txt` won't line up with the model's outputs. Predictions would come out with the wrong labels and nothing would report an error.

## Rules

- Keep only essential features; don't add extras that weren't asked for.
- Make minimal diffs.
- Don't refactor `MainActivity.kt` unless explicitly asked.

## Current focus

Improving detection accuracy for both static signs (static model) and motion signs (clip model).

## Architecture

### The ML runs natively in Kotlin, not in Dart

All camera capture, landmark detection and sign classification live in `android/app/src/main/kotlin/com/example/salinkamay/`:

- `MainActivity.kt` (~2700 lines) is the core. It owns a CameraX `PreviewView` drawn as a **native Android view on top of the Flutter UI** (positioned via `updateCameraPosition`), MediaPipe hand/face landmarking, the motion segmenter, both classifiers, the dataset-recording UI (also built natively in `setupRecordingUI`), and video import.
- `HandLandmarkDetector.kt` / `FaceExpressionHelper.kt`: MediaPipe Tasks wrappers (`hand_landmarker.task`, `face_landmarker.task`).
- `SignClassifier.kt`: static (single-frame) classifier using `static_model.tflite` + `labels.txt`.

Dart talks to it over two platform channels (used in `lib/screens/camera_translator_screen.dart` and `dataset_collector_screen.dart`):
- MethodChannel `com.example.salinkamay/camera`: `showCamera`, `hideCamera`, `toggleFlash`, `toggleSkeleton`, `toggleCameraActiveState`, `updateLabel`, `setTimer`, `setDetectMode` (`both`/`static`/`motion`), `getTimer`, `getAllLabels`. Native also calls back `openDatasetManager`.
- EventChannel `com.example.salinkamay/sign_predictions`: streams predictions to Flutter.

Native tuning constants (confidence threshold, segment lengths, motion/still speed thresholds, collector limits) are top-level `private const val`s at the top of `MainActivity.kt`.

### Two-model recognition

1. **Static model** – per-frame letters/numbers (`static_model.tflite`, `labels.txt`).
2. **Clip (motion) model** – Conv1D over a motion segment resampled to **60 frames × 88 features** (`clip_model.tflite`, `clip_labels.txt`). `MainActivity` detects motion start/stop by wrist speed, collects a segment, trims idle frames, resamples (`resampleSegment`), and classifies in `finishSegment`. Static letters seen during a segment are tracked in `segmentStaticLetters`.

### 88-feature frame layout (shared contract between Kotlin and Python)

Built in `normalizeHandLandmarks`:
- `[0:42]` left hand, 21 landmarks × (x,y), relative to wrist and scaled by wrist→middle-MCP distance
- `[42:84]` right hand, same
- `[84:86]` left wrist absolute (x,y), `[86:88]` right wrist absolute (x,y)

Clip frames (collector, translator segments) are 123 wide: `buildClipFrame` appends 29 face/body location features (`[88:102]` left hand, `[102:116]` right hand, `[116]` no-face flag; chest/shoulders estimated from the face), then 6 head features (`[117:119]` nose x,y, `[119]` yaw, `[120]` pitch, `[121]` roll, `[122]` no-head flag). `train_clip.py` pads older 88- and 117-column clips and sets the missing parts' flags to 1. At inference the clip input is cut to the model's own feature size, so 88-wide models still work. Static CSVs stay 88.

Handedness and x-sign are flipped for the front camera; rotation is applied to wrist coords. Any change here must be mirrored in the training scripts (e.g. `prep_clips.py`'s `mirror_clip` assumes this layout), and models must be retrained.

### Dataset → training → deploy pipeline

- The app records CSVs to the app's external files dir: `<LABEL>_<timestamp>.csv` (static, rows × 88) and `<LABEL>_clip_<timestamp>.csv` (60 × 88). These are copied into `dataset/` for training.
- Static: `train_static.py` reads non-clip CSVs in `dataset/` (first 84 cols) → writes `static_model.tflite` + `labels.txt` at repo root.
- Clip: the app's `clip_model.tflite` (28 labels) came from `train_clip.py`, which reads `*_clip_*.csv` in `dataset/`, skips labels 1–9, uppercases labels, and writes `clip_model.tflite` + `clip_labels.txt` at repo root. The other chain, `prep_clips.py` (resample + mirror augmentation) → `clips.npz` → `train_clip_nn.py` → `clip_model.keras` → `export_clip.py`, is currently inconsistent: `prep_clips.py` keeps all 37 clip labels, but `export_clip.py` writes only 6 hard-coded labels. `train_clip_model.py` is another all-in-one variant that enforces an `ALLOWED` label set.
- `check_clips.py`, `evaluate*.py`, `compare.py`, `count.py` are diagnostics. `training/` holds an older letter-model pipeline (`letter_model.tflite`, `label_map.json`).

**Deploying a model:** the native code loads from `android/app/src/main/assets/` (not `assets/models/`). After training, copy the `.tflite` and its label file there; label order must match the model's output indices. `assets/models/` is the Flutter asset bundle and is not what `MainActivity`/`SignClassifier` read.

### Flutter side

- `lib/main.dart`: named routes (`/`, `/home`, `/text_to_fsl`, `/settings`, `/camera_translator`, `/dataset_collector`, `/dataset_manager`) and `provider` state (`ThemeProvider` in `utils/app_theme.dart`, persisted dark mode via `shared_preferences`; `TimerController`).
- `camera_translator_screen.dart` (~2000 lines) is the main translator UI: hosts the native camera, consumes the prediction stream, builds sentences, TTS (`flutter_tts`).
- `text_to_fsl_screen.dart` plays sign videos from `assets/videos/`.
- `lib/services/tflite_service.dart`, `tts_service.dart` and `lib/ai/` are empty/stub; Dart-side `camera_service.dart`/`frame_processor.dart` are not the active inference path.
