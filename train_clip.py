import numpy as np
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split, cross_val_score, StratifiedKFold
from sklearn.metrics import classification_report, confusion_matrix

d = np.load("clips.npz")
X = d["X"].reshape(len(d["X"]), -1)   # flatten 60x88 -> 5280
y = d["y"]

model = RandomForestClassifier(n_estimators=300, class_weight="balanced", random_state=42)

# 5-fold cross-validation (honest score for a small dataset)
cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
scores = cross_val_score(model, X, y, cv=cv)
print("CV accuracy: %.3f (+/- %.3f)" % (scores.mean(), scores.std()))

# One hold-out split for the per-letter report
Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, stratify=y, random_state=42)
model.fit(Xtr, ytr)
pred = model.predict(Xte)
print(classification_report(yte, pred))
print("Confusion matrix (rows=true, cols=predicted):")
print(confusion_matrix(yte, pred, labels=sorted(set(y))))
print("Label order:", sorted(set(y)))
