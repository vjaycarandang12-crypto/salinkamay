import numpy as np
import tensorflow as tf
from sklearn.model_selection import train_test_split, StratifiedKFold, cross_val_score
from sklearn.ensemble import RandomForestClassifier
from sklearn.utils.class_weight import compute_class_weight
from sklearn.metrics import classification_report, confusion_matrix
import sys
import shutil

# ── Load data ────────────────────────────────────────────────────────────────
npz_path = r"C:\Salinkamay2Copy\clips.npz"
data = np.load(npz_path)
X = data["X"]   # shape: (N, 60, 88)
y = data["y"]

# ── Clip count per label ─────────────────────────────────────────────────────
unique, counts = np.unique(y, return_counts=True)
print("Clip count per label:")
for lbl, cnt in zip(unique, counts):
    print(f"  {lbl}: {cnt}")

# ── Safety check ─────────────────────────────────────────────────────────────
ALLOWED = {"INGATKA", "J", "SALAMAT", "TAPOSNA", "Z", "ñ"}
extra = set(str(l) for l in unique) - ALLOWED
if extra:
    print(f"\nERROR: Unexpected labels found: {extra}. Aborting.")
    sys.exit(1)
print(f"\nAll labels are in the allowed set. Proceeding...\n")

labels_sorted = sorted(set(str(l) for l in y))
label_to_idx = {lbl: idx for idx, lbl in enumerate(labels_sorted)}
y_idx = np.array([label_to_idx[str(l)] for l in y])

# ── Hold-out split ───────────────────────────────────────────────────────────
X_tr, X_val, y_tr, y_val = train_test_split(X, y_idx, test_size=0.2, stratify=y_idx, random_state=42)

# ── Random Forest benchmark (on flattened) ───────────────────────────────────
X_tr_flat = X_tr.reshape(len(X_tr), -1)
X_val_flat = X_val.reshape(len(X_val), -1)
rf = RandomForestClassifier(n_estimators=300, class_weight="balanced", random_state=42)
rf.fit(X_tr_flat, y_tr)
rf_pred = rf.predict(X_val_flat)
print("Random Forest Accuracy:", np.mean(rf_pred == y_val))

# ── Conv1D Model matching Android app input shape (1, 60, 88) ────────────────
cw = compute_class_weight("balanced", classes=np.arange(len(labels_sorted)), y=y_tr)
cw = {i: w for i, w in enumerate(cw)}

model = tf.keras.Sequential([
    tf.keras.layers.Input(shape=(60, 88)),
    tf.keras.layers.Conv1D(32, 5, padding="same", activation="relu"),
    tf.keras.layers.MaxPooling1D(2),
    tf.keras.layers.Conv1D(64, 5, padding="same", activation="relu"),
    tf.keras.layers.GlobalAveragePooling1D(),
    tf.keras.layers.Dropout(0.3),
    tf.keras.layers.Dense(32, activation="relu"),
    tf.keras.layers.Dense(len(labels_sorted), activation="softmax"),
])
model.compile(optimizer="adam", loss="sparse_categorical_crossentropy", metrics=["accuracy"])
model.fit(X_tr, y_tr, epochs=60, batch_size=16, validation_data=(X_val, y_val),
          class_weight=cw, verbose=0)

loss, acc = model.evaluate(X_val, y_val, verbose=0)
print(f"\nConv1D Validation Accuracy: {acc:.4f}")

pred_probs = model.predict(X_val, verbose=0)
preds = np.argmax(pred_probs, axis=1)

print("\nClassification Report (Conv1D):")
print(classification_report(y_val, preds, target_names=labels_sorted))
print("Confusion Matrix (rows=true, cols=predicted):")
print(confusion_matrix(y_val, preds))
print("Label order:", labels_sorted)

# ── Save Keras model ──────────────────────────────────────────────────────────
keras_path = r"C:\Salinkamay2Copy\clip_model.keras"
model.save(keras_path)
print(f"\nKeras model saved: {keras_path}")

# ── Convert to TFLite with input shape (1, 60, 88) ───────────────────────────
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()
tflite_path = r"C:\Salinkamay2Copy\clip_model.tflite"
with open(tflite_path, "wb") as f:
    f.write(tflite_model)
print(f"TFLite model saved: {tflite_path}")

# Copy to assets/models and android native assets
assets_tflite = r"C:\Salinkamay2Copy\assets\models\clip_model.tflite"
with open(assets_tflite, "wb") as f:
    f.write(tflite_model)
print(f"TFLite model copied to: {assets_tflite}")

android_assets_tflite = r"C:\Salinkamay2Copy\android\app\src\main\assets\clip_model.tflite"
with open(android_assets_tflite, "wb") as f:
    f.write(tflite_model)
print(f"TFLite model copied to: {android_assets_tflite}")

# ── Save labels file ──────────────────────────────────────────────────────────
labels_path = r"C:\Salinkamay2Copy\clip_labels.txt"
with open(labels_path, "w", encoding="utf-8") as f:
    f.write("\n".join(labels_sorted))
print(f"Labels saved: {labels_path}")

assets_labels = r"C:\Salinkamay2Copy\assets\clip_labels.txt"
shutil.copyfile(labels_path, assets_labels)
print(f"Labels copied to: {assets_labels}")

android_assets_labels = r"C:\Salinkamay2Copy\android\app\src\main\assets\clip_labels.txt"
shutil.copyfile(labels_path, android_assets_labels)
print(f"Labels copied to: {android_assets_labels}")
print("Final Labels:", labels_sorted)
