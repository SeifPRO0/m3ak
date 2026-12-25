# Ignore compile-time annotation processor references pulled in transitively
# by AutoValue / JavaPoet (not present in the Android runtime).
-dontwarn javax.lang.model.**
-dontwarn autovalue.shaded.com.squareup.javapoet.**
-dontwarn com.google.auto.value.processor.**

# Keep MediaPipe, Flogger, Protobuf, ONNX Runtime, TFLite, and ML Kit classes
-keep class com.google.mediapipe.** { *; }
-keep class com.google.common.flogger.** { *; }
-keep class com.google.protobuf.** { *; }
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
-keep class ai.onnxruntime.** { *; }
-keep class org.tensorflow.lite.** { *; }
-keep class com.m3ak.m3ak.MainActivity { *; }
