import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder
from sklearn.metrics import confusion_matrix, classification_report
import tensorflow as tf

DATA_PATH = r"C:\Salinkamay2Copy\training\combined_dataset.csv"
MODEL_PATH = r"C:\Salinkamay2Copy\training\letter_model.h5"

df = pd.read_csv(DATA_PATH)
X = df.drop(columns=["label"]).values.astype("float32")
y_raw = df["label"].values

encoder = LabelEncoder()
y = encoder.fit_transform(y_raw)

X_train, X_val, y_train, y_val = train_test_split(
    X, y, test_size=0.2, random_state=42, stratify=y
)

model = tf.keras.models.load_model(MODEL_PATH)
y_pred = np.argmax(model.predict(X_val), axis=1)

print(classification_report(y_val, y_pred, target_names=encoder.classes_, zero_division=0))

print("\nConfusion pairs (actual -> predicted, count):")
cm = confusion_matrix(y_val, y_pred)
for i, actual_label in enumerate(encoder.classes_):
    for j, predicted_label in enumerate(encoder.classes_):
        if i != j and cm[i][j] > 0:
            print(f"  {actual_label} -> {predicted_label}: {cm[i][j]}")