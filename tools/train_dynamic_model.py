"""
أداة تدريب نموذج لغة الإشارة العربية للكلمات الديناميكية (Sequence / Dynamic Signs)
Arabic Sign Language Dynamic Words Training Pipeline (Conv1D + BiLSTM / GRU)
"""

import os
import json
import numpy as np

# Vocabulary for dynamic Arabic words
DYNAMIC_VOCAB = [
    "مرحباً",
    "شكراً",
    "نعم",
    "لا",
    "أحبك",
    "مساعدة",
    "أنا بخير",
    "السلام عليكم",
    "كيف حالك",
    "معاك",
]

SEQUENCE_LENGTH = 30  # 30 frames per word
NUM_FEATURES = 63     # 21 hand landmarks * (x, y, z)


def build_dynamic_model(num_classes, sequence_length=30, num_features=63):
    """
    بناء شبكة عصبية هجينة خفيفة تجمع بين 1D-CNN و Bidirectional LSTM
    سريعة جداً وتستهلك أقل من 2 ميجابايت عند تصديرها كـ TFLite
    """
    import tensorflow as tf
    from tensorflow.keras import layers, models

    model = models.Sequential([
        layers.Input(shape=(sequence_length, num_features)),
        
        # 1. Feature extraction along time
        layers.Conv1D(64, kernel_size=3, padding='same', activation='relu'),
        layers.BatchNormalization(),
        layers.Dropout(0.2),

        # 2. Sequence learning with Bidirectional LSTM
        layers.Bidirectional(layers.LSTM(64, return_sequences=False)),
        layers.BatchNormalization(),
        layers.Dropout(0.3),

        # 3. Dense Classification Head
        layers.Dense(64, activation='relu'),
        layers.Dropout(0.2),
        layers.Dense(num_classes, activation='softmax')
    ])

    model.compile(
        optimizer='adam',
        loss='categorical_crossentropy',
        metrics=['accuracy']
    )
    return model


def convert_to_tflite(keras_model, output_path="assets/dynamic_words_model.tflite"):
    """
    تحويل النموذج إلى TFLite محسّن للعمل على الهواتف الذكية وتطبيق Flutter
    """
    import tensorflow as tf

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    converter = tf.lite.TFLiteConverter.from_keras_model(keras_model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    tflite_model = converter.convert()

    with open(output_path, "wb") as f:
        f.write(tflite_model)

    print(f"✅ تم حفظ نموذج TFLite بنجاح في: {output_path} (الحجم: {len(tflite_model)/1024:.2f} KB)")


if __name__ == "__main__":
    print("=" * 60)
    print("تدريب نموذج الكلمات الديناميكية للغة الإشارة العربية")
    print(f"الكلمات المستهدفة ({len(DYNAMIC_VOCAB)}): {', '.join(DYNAMIC_VOCAB)}")
    print("=" * 60)

    try:
        import tensorflow as tf
        model = build_dynamic_model(len(DYNAMIC_VOCAB), SEQUENCE_LENGTH, NUM_FEATURES)
        model.summary()

        # Generate sample baseline weights to create initial working TFLite
        dummy_X = np.random.randn(20, SEQUENCE_LENGTH, NUM_FEATURES).astype(np.float32)
        dummy_y = tf.keras.utils.to_categorical(np.random.randint(0, len(DYNAMIC_VOCAB), 20), len(DYNAMIC_VOCAB))
        model.fit(dummy_X, dummy_y, epochs=1, verbose=0)

        convert_to_tflite(model, output_path="../assets/dynamic_words_model.tflite")
        print("\n✅ تم تجهيز النموذج الأولي بنجاح.")
    except Exception as e:
        print(f"ملاحظة: لتشغيل السكربت يرجى توفر مكتبة tensorflow في بيئة بايثون: {e}")
