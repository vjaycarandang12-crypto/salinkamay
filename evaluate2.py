import glob
import os
import numpy as np
import pandas as pd
from collections import defaultdict, Counter
from sklearn.ensemble import RandomForestClassifier

by_label = defaultdict(list)
for f in sorted(glob.glob("dataset/*.csv")):       # oldest first
    name = os.path.basename(f)
    if "_clip_" in name:
        continue
    df = pd.read_csv(f, header=None)
    if df.shape[1] != 88:
        continue
    fr = df.iloc[:, :84].values
    fr = fr[np.abs(fr).sum(axis=1) > 0]            # drop empty (no hand) frames
    if len(fr):
        by_label[name.split("_")[0]].append(fr)

Xtr, ytr, test_files = [], [], []
for label, files in by_label.items():
    cut = int(len(files) * 0.8)
    for fr in files[:cut]:
        Xtr.append(fr); ytr += [label] * len(fr)
    test_files += [(label, fr) for fr in files[cut:]]

model = RandomForestClassifier(n_estimators=200, n_jobs=-1, random_state=42)
model.fit(np.vstack(Xtr), ytr)

ok, wrong = 0, Counter()
for label, fr in test_files:
    votes = Counter(model.predict(fr))
    pred = votes.most_common(1)[0][0]
    if pred == label:
        ok += 1
    else:
        wrong[(label, pred)] += 1

print("accuracy:", round(ok / len(test_files), 3), "on", len(test_files), "files")
for (t, p), n in wrong.most_common(10):
    print(f"{t} predicted as {p}: {n}")
