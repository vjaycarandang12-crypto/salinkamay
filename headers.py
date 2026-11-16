import pandas as pd
a = pd.read_csv("dataset/A_20260911_130511.csv") if False else None
import glob
f84 = next(f for f in glob.glob("dataset/H_*.csv") if pd.read_csv(f).shape[1] == 84)
f88 = next(f for f in glob.glob("dataset/H_*.csv") if pd.read_csv(f).shape[1] == 88)
for f in (f84, f88):
    df = pd.read_csv(f)
    print(f, df.shape)
    print(list(df.columns[:3]), "...", list(df.columns[-6:]))
