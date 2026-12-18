# Flutter Wrapper Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.provider.** { *; }
-keep class io.flutter.plugin.editing.** { *; }

# Flutter Quill Rules
-keep class com.onepreference.quill.** { *; }

# Keep attributes for reflection/annotations
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Suppress warnings
-dontwarn **
