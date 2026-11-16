import glob, os, pandas as pd
from collections import Counter

new, old = Counter(), Counter()
for f in glob.glob("dataset/*.csv"):
    label = os.path.basename(f).split("_")[0]
    if label in ("J", "Z", "ñ"):
        continue
    cols = pd.read_csv(f, header=None, nrows=1).shape[1]
    (new if cols == 88 else old)[label] += 1

for label in sorted(set(new) | set(old)):
    print(label, "new:", new[label], "old:", old[label])
