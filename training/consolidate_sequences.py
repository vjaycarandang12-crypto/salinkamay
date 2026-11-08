import os
import csv
import numpy as np

DATASET_DIR = r"C:\Salinkamay2Copy\dataset"
OUTPUT_DIR = r"C:\Salinkamay2Copy\training"
SEQ_LEN = 30  # Fixed sequence length every recording will be padded/truncated to

def load_frames(filepath):
    frames = []
    with open(filepath, "r", encoding="utf-8") as f:
        reader = csv.reader(f)
        for row in reader:
            if len(row) != 84:
                continue
            frames.append([float(v) for v in row])
    return frames

def pad_or_truncate(frames, seq_len):
    frames = np.array(frames, dtype="float32")
    n = len(frames)
    if n == 0:
        return None
    if n >= seq_len:
        # Truncate: evenly sample seq_len frames across the whole recording
        idx = np.linspace(0, n - 1, seq_len).astype(int)
        return frames[idx]
    else:
        # Pad: repeat the last frame until we reach seq_len
        pad_count = seq_len - n
        last_frame = frames[-1:]
        padding = np.repeat(last_frame, pad_count, axis=0)
        return np.vstack([frames, padding])

# Quick frame-count check across all files before consolidating
frame_counts = []
for filename in os.listdir(DATASET_DIR):
    if not filename.endswith(".csv"):
        continue
    filepath = os.path.join(DATASET_DIR, filename)
    frames = load_frames(filepath)
    frame_counts.append(len(frames))

if frame_counts:
    print(f"Frame count stats — min: {min(frame_counts)}, max: {max(frame_counts)}, avg: {sum(frame_counts)/len(frame_counts):.1f}")

sequences = []
labels = []
labels_seen = {}

for filename in os.listdir(DATASET_DIR):
    if not filename.endswith(".csv"):
        continue
    label = filename.split("_")[0]
    filepath = os.path.join(DATASET_DIR, filename)

    frames = load_frames(filepath)
    seq = pad_or_truncate(frames, SEQ_LEN)
    if seq is None:
        print(f"Skipping empty file: {filename}")
        continue

    sequences.append(seq)
    labels.append(label)
    labels_seen[label] = labels_seen.get(label, 0) + 1

X = np.array(sequences, dtype="float32")  # shape: (num_recordings, 30, 84)
y = np.array(labels)

np.save(os.path.join(OUTPUT_DIR, "sequences_X.npy"), X)
np.save(os.path.join(OUTPUT_DIR, "sequences_y.npy"), y)

print(f"Done. Saved {len(sequences)} sequences, shape {X.shape}")
print("Sequences per label:")
for label, count in sorted(labels_seen.items()):
    print(f"  {label}: {count}")