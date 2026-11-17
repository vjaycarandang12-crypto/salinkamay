import os, glob
import pandas as pd
from collections import Counter

folder = r"C:\Salinkamay2Copy\dataset"
files = glob.glob(os.path.join(folder, "*_clip_*.csv"))
print("Total clip files:", len(files))

labels = Counter()
shapes = Counter()
for f in files:
    labels[os.path.basename(f).split("_")[0]] += 1
    df = pd.read_csv(f, header=None)
    shapes[df.shape] += 1

print("Per label:", dict(labels))
print("Shapes (rows, cols):", dict(shapes))
