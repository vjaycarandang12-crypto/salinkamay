import os, glob
import numpy as np
import pandas as pd
from collections import Counter
from scipy.interpolate import interp1d

folder = r"C:\Salinkamay2Copy\dataset"
X, y = [], []

def resample_clip(arr, target_len=60):
    n, f = arr.shape
    if n == target_len:
        return arr
    x_old = np.linspace(0, 1, n)
    x_new = np.linspace(0, 1, target_len)
    f_interp = interp1d(x_old, arr, axis=0, kind='linear')
    return f_interp(x_new).astype(np.float32)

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
    val = df.values.astype("float32")
    
    # If 84 columns (early recordings without explicit wrist columns), pad to 88
    if val.shape[1] == 84:
        padded = np.zeros((val.shape[0], 88), dtype=np.float32)
        padded[:, :84] = val
        padded[:, 84:86] = val[:, 0:2]    # Left wrist from landmark 0
        padded[:, 86:88] = val[:, 42:44]  # Right wrist from landmark 0
        val = padded

    if val.shape[1] == 88 and val.shape[0] >= 20:
        val_60 = resample_clip(val, 60)
        lbl = os.path.basename(f).split("_")[0]
        X.append(val_60)
        y.append(lbl)
        X.append(mirror_clip(val_60))
        y.append(lbl)

X = np.array(X)
y = np.array(y)
print("X shape:", X.shape)
print("Per label:", dict(Counter(y)))

np.savez("clips.npz", X=X, y=y)
print("Saved clips.npz")
