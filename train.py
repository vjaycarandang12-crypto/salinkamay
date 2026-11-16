import glob
import os
import numpy as np
import pandas as pd
import joblib
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import classification_report

X, y = [], []

for f in glob.glob("dataset/*.csv"):
    name = os.path.basename(f)
    if "_clip_" in name:         # skip all motion clips, any label
        continue
    label = name.split("_")[0]
    df = pd.read_csv(f, header=None)
    if df.shape[1] != 88:        # skip old-format files
        continue
    frames = df.iloc[:, :84].values      # hand points only, no wrist position
    X.append(frames.mean(axis=0))        # average of the 30 frames
    y.append(label)

X, y = np.array(X), np.array(y)
print("files used:", len(y), "| letters:", len(set(y)))

Xtr, Xte, ytr, yte = train_test_split(
    X, y, test_size=0.2, stratify=y, random_state=42
)
model = RandomForestClassifier(n_estimators=300, random_state=42).fit(Xtr, ytr)

print(classification_report(yte, model.predict(Xte), zero_division=0))
joblib.dump(model, "static_model.joblib")
print("saved static_model.joblib")
