import os, glob
import pandas as pd

ROOT = r"C:\Salinkamay2Copy"
SRC = os.path.join(ROOT, "dataset")
OUT = os.path.join(ROOT, "dataset_converted")
os.makedirs(OUT, exist_ok=True)

STATIC_LABELS = [str(i) for i in range(1, 10)]

n = 0
for f in glob.glob(os.path.join(SRC, "*_clip_*.csv")):
    name = os.path.basename(f)
    label, rest = name.split("_clip_")
    if label.upper() not in STATIC_LABELS:
        continue
    stamp = rest.replace(".csv", "")
    df = pd.read_csv(f, header=None)
    if df.shape != (60, 88):
        continue
    for part in range(2):
        chunk = df.iloc[part * 30:(part + 1) * 30]
        chunk.to_csv(os.path.join(OUT, f"{label}_{stamp}{part}.csv"),
                     header=False, index=False)
        n += 1

print("Created", n, "static files in", OUT)
