import os, glob
import numpy as np
import pandas as pd
from collections import Counter

folder = r"C:\Salinkamay2Copy\dataset"
X, y = [], []

def mirror_clip(clip):
    m = clip.copy()
    m[:, 0:84:2] = -m[:, 0:84:2]
    left = m[:, 0:42].copy()
    right = m[:, 42:84].copy()
    m[:, 0:42] = right
    m[:, 42:84] = left
    for frame in m:
        if frame[84] != 0 or frame[85] != 0:
            frame[84] = 1.0 - frame[84]
        if frame[86] != 0 or frame[87] != 0:
            frame[86] = 1.0 - frame[86]
        lw = frame[84:86].copy()
        rw = frame[86:88].copy()
        frame[84:86] = rw
        frame[86:88] = lw
    return m

for f in glob.glob(os.path.join(folder, "*_clip_*.csv")):
    df = pd.read_csv(f, header=None)
    if df.shape == (60, 88):
        val = df.values.astype("float32")
        lbl = os.path.basename(f).split("_")[0]
        X.append(val)
        y.append(lbl)
        X.append(mirror_clip(val))
        y.append(lbl)

X = np.array(X)
y = np.array(y)
print("X shape:", X.shape)
print("Per label:", dict(Counter(y)))

np.savez("clips.npz", X=X, y=y)
print("Saved clips.npz")
