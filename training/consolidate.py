import os
import csv

DATASET_DIR = r"C:\Salinkamay2Copy\dataset"
OUTPUT_DIR = r"C:\Salinkamay2Copy\training"
OUTPUT_FILE = os.path.join(OUTPUT_DIR, "combined_dataset.csv")

os.makedirs(OUTPUT_DIR, exist_ok=True)

rows_written = 0
labels_seen = {}

with open(OUTPUT_FILE, "w", newline="", encoding="utf-8") as out_f:
    writer = csv.writer(out_f)
    writer.writerow([f"v{i}" for i in range(84)] + ["label"])

    for filename in os.listdir(DATASET_DIR):
        if not filename.endswith(".csv"):
            continue
        label = filename.split("_")[0]
        filepath = os.path.join(DATASET_DIR, filename)

        with open(filepath, "r", encoding="utf-8") as in_f:
            reader = csv.reader(in_f)
            for row in reader:
                if len(row) != 84:
                    continue
                writer.writerow(row + [label])
                rows_written += 1
                labels_seen[label] = labels_seen.get(label, 0) + 1

print(f"Done. Wrote {rows_written} rows to {OUTPUT_FILE}")
print("Rows per label:")
for label, count in sorted(labels_seen.items()):
    print(f"  {label}: {count}")