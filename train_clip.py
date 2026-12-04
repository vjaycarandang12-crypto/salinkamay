import os, glob, collections
import numpy as np, pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.metrics import classification_report, confusion_matrix
import tensorflow as tf
from tensorflow.keras import layers, models

ROOT = r"C:\Salinkamay2Copy"
folders = [os.path.join(ROOT, "dataset")]
EXCLUDE = [str(i) for i in range(1, 10)]   # static signs, handled by static model
EXCLUDE += ["KAMUSTA"]                     # removed from the translator

# Frame = 88 hand + 29 face/body + 6 head features (see buildClipFrame in MainActivity.kt).
# Older clips are padded with zeros and their missing parts flagged:
#   88 columns  -> no face, no head;  117 columns -> no head.
HAND_FEATS = 88
FACE_END = 117          # face/body block ends here (no-face flag at 116)
FACE_FLAG = 116
HEAD_FLAG = 122
FEATS = 123
FACE_DROP_RATE = 0.3    # extra training copies of new clips with face info hidden
HEAD_DROP_RATE = 0.3    # extra training copies with head info hidden

def hide_face(clip):
    clip = clip.copy()
    clip[:, HAND_FEATS:] = 0
    clip[:, FACE_FLAG] = 1
    clip[:, HEAD_FLAG] = 1
    return clip

def hide_head(clip):
    clip = clip.copy()
    clip[:, FACE_END:] = 0
    clip[:, HEAD_FLAG] = 1
    return clip

def pad(clip):
    return np.pad(clip, ((0, 0), (0, FEATS - clip.shape[1])))

X, y = [], []
for folder in folders:
    for f in glob.glob(os.path.join(folder, "**", "*_clip_*.csv"), recursive=True):
        label = os.path.basename(f).split("_clip_")[0].upper()
        if label in EXCLUDE:
            continue
        try:
            df = pd.read_csv(f, header=None)
        except Exception:
            continue
        if df.shape == (60, HAND_FEATS):
            X.append(hide_face(pad(df.values.astype("float32"))))
        elif df.shape == (60, FACE_END):
            X.append(hide_head(pad(df.values.astype("float32"))))
        elif df.shape == (60, FEATS):
            X.append(df.values.astype("float32"))
        else:
            continue
        y.append(label)

X = np.array(X)
print("Clips per label:", dict(collections.Counter(y)))
print("Clips with face info:", int((X[:, :, FACE_FLAG].mean(axis=1) < 1).sum()), "of", len(X))
print("Clips with head info:", int((X[:, :, HEAD_FLAG].mean(axis=1) < 1).sum()), "of", len(X))

labels = sorted(set(y))
idx = {l: i for i, l in enumerate(labels)}
Y = np.array([idx[l] for l in y])

Xtr, Xte, ytr, yte = train_test_split(X, Y, test_size=0.2, stratify=Y, random_state=42)

# Teach the model to work with and without face/head info, so labels that only have old clips aren't penalized
rng = np.random.default_rng(42)
has_face = Xtr[:, :, FACE_FLAG].mean(axis=1) < 1
has_head = Xtr[:, :, HEAD_FLAG].mean(axis=1) < 1
pick_face = np.where(has_face & (rng.random(len(Xtr)) < FACE_DROP_RATE))[0]
pick_head = np.where(has_head & (rng.random(len(Xtr)) < HEAD_DROP_RATE))[0]
extra = [hide_face(c) for c in Xtr[pick_face]] + [hide_head(c) for c in Xtr[pick_head]]
if extra:
    ytr = np.concatenate([ytr, ytr[pick_face], ytr[pick_head]])
    Xtr = np.concatenate([Xtr, np.array(extra)])

counts = np.bincount(ytr)
cw = {i: len(ytr) / (len(counts) * c) for i, c in enumerate(counts)}

model = models.Sequential([
    layers.Input(shape=(60, FEATS)),
    layers.GaussianNoise(0.01),
    layers.Conv1D(64, 5, padding="same", activation="relu"),
    layers.BatchNormalization(),
    layers.Conv1D(64, 5, padding="same", activation="relu"),
    layers.MaxPooling1D(2),
    layers.Conv1D(128, 3, padding="same", activation="relu"),
    layers.GlobalAveragePooling1D(),
    layers.Dropout(0.3),
    layers.Dense(64, activation="relu"),
    layers.Dense(len(labels), activation="softmax"),
])
model.compile(optimizer="adam", loss="sparse_categorical_crossentropy", metrics=["accuracy"])

model.fit(Xtr, ytr, validation_data=(Xte, yte), epochs=200, batch_size=16,
          class_weight=cw, verbose=2,
          callbacks=[tf.keras.callbacks.EarlyStopping(patience=25, restore_best_weights=True),
                     tf.keras.callbacks.ReduceLROnPlateau(factor=0.5, patience=8, min_lr=1e-5)])

pred = model.predict(Xte).argmax(axis=1)
print("\nHold-out accuracy:", (pred == yte).mean())
print(classification_report(yte, pred, target_names=labels))
print(confusion_matrix(yte, pred))

conv = tf.lite.TFLiteConverter.from_keras_model(model)
open(os.path.join(ROOT, "clip_model.tflite"), "wb").write(conv.convert())
open(os.path.join(ROOT, "clip_labels.txt"), "w", encoding="utf-8").write("\n".join(labels))
print("Saved clip_model.tflite + clip_labels.txt, labels:", labels)
