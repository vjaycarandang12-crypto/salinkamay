import numpy as np
import tensorflow as tf

model = tf.keras.models.load_model("clip_model.keras")

converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite = converter.convert()
open("clip_model.tflite", "wb").write(tflite)

labels = ["INGATKA", "J", "SALAMAT", "TAPOSNA", "Z", "ñ"]
with open("clip_labels.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(labels))

# Sanity check: tflite output should match keras output
d = np.load("clips.npz")
x = d["X"][:5]
interp = tf.lite.Interpreter(model_content=tflite)
interp.allocate_tensors()
inp, out = interp.get_input_details()[0], interp.get_output_details()[0]
print("Input shape:", inp["shape"], "Output shape:", out["shape"])

max_diff = 0
for i in range(len(x)):
    interp.set_tensor(inp["index"], x[i:i+1])
    interp.invoke()
    t = interp.get_tensor(out["index"])[0]
    k = model.predict(x[i:i+1], verbose=0)[0]
    max_diff = max(max_diff, np.abs(t - k).max())
print("Max difference keras vs tflite:", max_diff)
print("Saved clip_model.tflite and clip_labels.txt")
