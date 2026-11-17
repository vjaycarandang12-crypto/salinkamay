import numpy as np
import tensorflow as tf
from sklearn.model_selection import train_test_split
from sklearn.utils.class_weight import compute_class_weight

d = np.load("clips.npz")
X, y_raw = d["X"], d["y"]
labels = sorted(set(y_raw))
y = np.array([labels.index(v) for v in y_raw])

Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, stratify=y, random_state=42)

cw = compute_class_weight("balanced", classes=np.arange(len(labels)), y=ytr)
cw = {i: w for i, w in enumerate(cw)}

model = tf.keras.Sequential([
    tf.keras.layers.Input(shape=(60, 88)),
    tf.keras.layers.Conv1D(32, 5, padding="same", activation="relu"),
    tf.keras.layers.MaxPooling1D(2),
    tf.keras.layers.Conv1D(64, 5, padding="same", activation="relu"),
    tf.keras.layers.GlobalAveragePooling1D(),
    tf.keras.layers.Dropout(0.3),
    tf.keras.layers.Dense(32, activation="relu"),
    tf.keras.layers.Dense(len(labels), activation="softmax"),
])
model.compile(optimizer="adam", loss="sparse_categorical_crossentropy", metrics=["accuracy"])

model.fit(Xtr, ytr, epochs=60, batch_size=16, validation_data=(Xte, yte),
          class_weight=cw, verbose=2)

loss, acc = model.evaluate(Xte, yte, verbose=0)
print("Hold-out accuracy: %.3f" % acc)
print("Label order:", labels)

model.save("clip_model.keras")
print("Saved clip_model.keras")
