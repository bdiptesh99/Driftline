# Keep ONNX Runtime Java/JNI classes when release minification is enabled.
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**
