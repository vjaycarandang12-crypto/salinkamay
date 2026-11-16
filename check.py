import glob, os, pandas as pd
from collections import defaultdict, Counter

stats = defaultdict(Counter)
for f in glob.glob("dataset/*.csv"):
    label = os.path.basename(f).split("_")[0]
    df = pd.read_csv(f)
    stats[label][(len(df), df.shape[1])] += 1

for label in sorted(stats):
    print(label, sum(stats[label].values()), "files", dict(stats[label].most_common(3)))
