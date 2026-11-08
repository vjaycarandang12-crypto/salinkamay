import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder
import tensorflow as tf

DATA_PATH = r"C:\Salinkamay2Copy\training\combined_dataset.csv"
MODEL_OUT = r"C:\Salinkamay2Copy\training\letter_model.h5"

df = pd.read_csv(DATA_PATH)
X = df.drop(columns=["label"]).values.astype("float32")
y_raw = df["label"].values

encoder = LabelEncoder()
y = encoder.fit_transform(y_raw)
num_classes = len(encoder.classes_)
print(f"Classes ({num_classes}):", list(encoder.classes_))

X_train, X_val, y_train, y_val = train_test_split(
    X, y, test_size=0.2, random_state=42, stratify=y
)
print(f"Train samples: {len(X_train)}, Validation samples: {len(X_val)}")

model = tf.keras.Sequential([
    tf.keras.layers.Input(shape=(84,)),
    tf.keras.layers.Dense(128, activation="relu"),
    tf.keras.layers.Dropout(0.3),
    tf.keras.layers.Dense(64, activation="relu"),
    tf.keras.layers.Dropout(0.3),
    tf.keras.layers.Dense(num_classes, activation="softmax"),
])

model.compile(
    optimizer="adam",
    loss="sparse_categorical_crossentropy",
    metrics=["accuracy"],
)

model.summary()

history = model.fit(
    X_train, y_train,
    validation_data=(X_val, y_val),
    epochs=50,
    batch_size=16,
)

model.save(MODEL_OUT)
print(f"Model saved to {MODEL_OUT}")

import json
label_map = {int(i): label for i, label in enumerate(encoder.classes_)}
with open(r"C:\Salinkamay2Copy\training\label_map.json", "w", encoding="utf-8") as f:
    json.dump(label_map, f, ensure_ascii=False, indent=2)
print("Label map saved.")