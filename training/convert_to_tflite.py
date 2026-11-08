import tensorflow as tf

MODEL_PATH = r"C:\Salinkamay2Copy\training\letter_model.h5"
TFLITE_OUT = r"C:\Salinkamay2Copy\training\letter_model.tflite"

model = tf.keras.models.load_model(MODEL_PATH)

converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()

with open(TFLITE_OUT, "wb") as f:
    f.write(tflite_model)

print(f"TFLite model saved to {TFLITE_OUT}")