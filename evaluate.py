import glob
import os
import numpy as np
import pandas as pd
from collections import defaultdict, Counter
from sklearn.ensemble import RandomForestClassifier

by_label = defaultdict(list)
for f in sorted(glob.glob("dataset/*.csv")):      # sorted = oldest first
    name = os.path.basename(f)
    if "_clip_" in name:
        continue
    df = pd.read_csv(f, header=None)
    if df.shape[1] != 88:
        continue
    by_label[name.split("_")[0]].append(df.iloc[:, :84].values.mean(axis=0))

Xtr, ytr, Xte, yte = [], [], [], []
for label, vecs in by_label.items():
    cut = int(len(vecs) * 0.8)
    Xtr += vecs[:cut];  ytr += [label] * cut
    Xte += vecs[cut:];  yte += [label] * (len(vecs) - cut)

model = RandomForestClassifier(n_estimators=300, random_state=42)
model.fit(np.array(Xtr), ytr)
pred = model.predict(np.array(Xte))

print("accuracy:", round(float(np.mean(pred == np.array(yte))), 3), "on", len(yte), "files")
wrong = Counter((t, p) for t, p in zip(yte, pred) if t != p)
for (t, p), n in wrong.most_common(10):
    print(f"{t} predicted as {p}: {n}")
