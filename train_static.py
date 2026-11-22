import glob
import os
import numpy as np
import pandas as pd
from collections import defaultdict, Counter
import tensorflow as tf

tf.keras.utils.set_random_seed(42)

by_label = defaultdict(list)
for f in sorted(glob.glob("dataset/*.csv")):       # oldest first
    name = os.path.basename(f)
    if "_clip_" in name:
        continue
    df = pd.read_csv(f, header=None)
    if df.shape[1] != 88:
        continue
    fr = df.iloc[:, :84].values.astype("float32")
    fr = fr[np.abs(fr).sum(axis=1) > 0]            # drop empty frames
    if len(fr):
        by_label[name.split("_")[0]].append(fr)

labels = sorted(by_label)
idx = {l: i for i, l in enumerate(labels)}

def stack(items):
    X = np.vstack([fr for _, fr in items])
    y = np.concatenate([[idx[l]] * len(fr) for l, fr in items])
    return X, y

def train(X, y):
    counts = np.bincount(y, minlength=len(labels))
    weight = {i: len(y) / (len(labels) * c) for i, c in enumerate(counts)}
    model = tf.keras.Sequential([
        tf.keras.Input(shape=(84,)),
        tf.keras.layers.Dense(128, activation="relu"),
        tf.keras.layers.Dropout(0.3),
        tf.keras.layers.Dense(64, activation="relu"),
        tf.keras.layers.Dense(len(labels), activation="softmax"),
    ])
    model.compile("adam", "sparse_categorical_crossentropy", metrics=["accuracy"])
    model.fit(X, y, epochs=40, batch_size=64, class_weight=weight, verbose=0)
    return model

# Stage 1: honest check (train on older files, test on newest 20%)
train_items, test_items = [], []
for l, files in by_label.items():
    cut = int(len(files) * 0.8)
    train_items += [(l, fr) for fr in files[:cut]]
    test_items += [(l, fr) for fr in files[cut:]]

model = train(*stack(train_items))
ok, wrong = 0, Counter()
for l, fr in test_items:
    pred = labels[Counter(model.predict(fr, verbose=0).argmax(axis=1)).most_common(1)[0][0]]
    if pred == l:
        ok += 1
    else:
        wrong[(l, pred)] += 1
print("honest accuracy:", round(ok / len(test_items), 3), "on", len(test_items), "files")
for (t, p), n in wrong.most_common(8):
    print(f"{t} predicted as {p}: {n}")

# Stage 2: final model on ALL files, exported for the app
all_items = [(l, fr) for l, files in by_label.items() for fr in files]
final = train(*stack(all_items))
tflite = tf.lite.TFLiteConverter.from_keras_model(final).convert()
open("static_model.tflite", "wb").write(tflite)
open("labels.txt", "w", encoding="utf-8").write("\n".join(labels))
print("saved static_model.tflite and labels.txt |", len(labels), "labels")
