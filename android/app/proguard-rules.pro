# Flutter & AndroidX keep dasar
-keep class io.flutter.** { *; }
-keep class androidx.camera.** { *; }
-keep class com.google.android.gms.** { *; }

# Flutter's deferred-component integration is unused by this app.
-dontwarn com.google.android.play.core.**

# ML Kit / Barcode Scanner (umum di mobile_scanner & QR plugin)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.odml.** { *; }
-dontwarn com.google.mlkit.**

# Jaga-jaga kalau pakai ZXing / JNI / native callback
-keep class com.google.zxing.** { *; }
-keepattributes SourceFile,LineNumberTable
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Kalau pakai Shorebird (opsional, aman)
-keep class dev.shorebird.** { *; }
-dontwarn dev.shorebird.**