import glob, pandas as pd

for name, cols in (("old", 84), ("new", 88)):
    f = next(f for f in glob.glob("dataset/H_*.csv")
             if pd.read_csv(f, header=None).shape[1] == cols)
    df = pd.read_csv(f, header=None)
    block = df.iloc[:, :84].values
    print(name, f, df.shape, "min", block.min().round(3), "max", block.max().round(3))
    print(df.iloc[0, :6].round(3).tolist())
