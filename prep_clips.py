import os, glob
import numpy as np
import pandas as pd
from collections import Counter

folder = r"C:\Salinkamay2Copy\dataset"
X, y = [], []

for f in glob.glob(os.path.join(folder, "*_clip_*.csv")):
    df = pd.read_csv(f, header=None)
    if df.shape == (60, 88):
        X.append(df.values.astype("float32"))
        y.append(os.path.basename(f).split("_")[0])

X = np.array(X)
y = np.array(y)
print("X shape:", X.shape)
print("Per label:", dict(Counter(y)))

np.savez("clips.npz", X=X, y=y)
print("Saved clips.npz")
