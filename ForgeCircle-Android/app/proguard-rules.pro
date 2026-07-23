# ForgeCircle Android — ProGuard Rules

# Supabase
-keep class io.github.jan_tenert.supabase.** { *; }
-keepclassmembers class io.github.jan_tenert.supabase.** { *; }

# Kotlinx Serialization
-keepattributes *Annotation*, InnerClasses
-dontnote kotlinx.serialization.AnnotationsKt
-keepclassmembers class kotlinx.serialization.json.** {
    *** Companion;
}
-keepclasseswithmembers class kotlinx.serialization.json.** {
    kotlinx.serialization.KSerializer serializer(...);
}
-keep,includedescriptorclasses class com.forgecircle.**$$serializer { *; }
-keepclassmembers class com.forgecircle.** {
    *** Companion;
}
-keepclasseswithmembers class com.forgecircle.** {
    kotlinx.serialization.KSerializer serializer(...);
}

# Hilt
-keep class dagger.hilt.** { *; }
-keep class javax.inject.** { *; }
-keep class * extends androidx.lifecycle.ViewModel { *; }

# Room
-keep class androidx.room.** { *; }

# Ktor
-keep class io.ktor.** { *; }
-dontwarn io.ktor.**

# Coil
-keep class coil3.** { *; }

# Sentry
-keep class io.sentry.** { *; }

# OkHttp (used by Coil network)
-dontwarn okhttp3.**
-dontwarn okio.**

# Strip logging in release builds to prevent data leakage
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
    public static int w(...);
    public static int e(...);
}
-assumenosideeffects class timber.log.Timber {
    public static void v(...);
    public static void d(...);
    public static void i(...);
    public static void w(...);
    public static void e(...);
    public static void tag(...);
}

# P1-SEC: Obfuscate sensitive auth/token classes to prevent reverse engineering
# Keep class structure for serialization but obfuscate names
-keep,allowobfuscation class com.forgecircle.core.auth.** { *; }
-keep,allowobfuscation class com.forgecircle.core.datastore.SessionDataStore { *; }
-keep,allowobfuscation class com.forgecircle.core.network.SupabaseClientProvider { *; }

# P1-SEC: Remove debug info from release builds
-renamesourcefileattribute SourceFile
-keepattributes SourceFile,LineNumberTable

# P1-SEC: Optimize and shrink more aggressively
-optimizepasses 5
-allowaccessmodification
-mergeinterfacesaggressively
