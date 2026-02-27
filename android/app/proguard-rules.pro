# Flutter — keep all generated classes
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Firebase — must not be obfuscated
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# Crashlytics — keep stack trace info
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
-keep class com.google.firebase.crashlytics.** { *; }

# Supabase / Ktor networking
-keep class io.ktor.** { *; }
-keep class kotlinx.serialization.** { *; }
-dontwarn io.ktor.**

# Dio / OkHttp
-dontwarn okhttp3.**
-dontwarn okio.**

# Keep Kotlin metadata for reflection
-keep class kotlin.Metadata { *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# model_viewer_plus WebView bridge
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# image_picker file provider
-keep class androidx.core.content.FileProvider { *; }

# Bypass missing class warnings for Flutter embedding & Play Core (share_plus, webview, etc.)
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.**
-dontwarn io.flutter.plugins.**
