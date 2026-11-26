import os, glob, collections
import numpy as np, pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.metrics import classification_report, confusion_matrix
import tensorflow as tf
from tensorflow.keras import layers, models

ROOT = r"C:\Salinkamay2Copy"
folders = [os.path.join(ROOT, "dataset")]
EXCLUDE = [str(i) for i in range(1, 10)]   # static signs, handled by static model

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
        if df.shape != (60, 88):
            continue
        X.append(df.values.astype("float32"))
        y.append(label)

X = np.array(X)
print("Clips per label:", dict(collections.Counter(y)))

labels = sorted(set(y))
idx = {l: i for i, l in enumerate(labels)}
Y = np.array([idx[l] for l in y])

Xtr, Xte, ytr, yte = train_test_split(X, Y, test_size=0.2, stratify=Y, random_state=42)

counts = np.bincount(ytr)
cw = {i: len(ytr) / (len(counts) * c) for i, c in enumerate(counts)}

model = models.Sequential([
    layers.Input(shape=(60, 88)),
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
