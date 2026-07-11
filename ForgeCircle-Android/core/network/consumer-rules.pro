# ForgeCircle core:network — Consumer ProGuard Rules

# Supabase Kotlin SDK
-keep class io.github.jan.supabase.** { *; }
-keepclassmembers class io.github.jan.supabase.** { *; }

# Ktor
-keep class io.ktor.** { *; }
-dontwarn io.ktor.**

# Kotlinx Serialization
-keepattributes *Annotation*, InnerClasses
-dontnote kotlinx.serialization.AnnotationsKt
-keepclassmembers class kotlinx.serialization.json.** {
    *** Companion;
}
-keepclasseswithmembers class kotlinx.serialization.json.** {
    kotlinx.serialization.KSerializer serializer(...);
}
-keep,includedescriptorclasses class com.forgecircle.core.network.**$$serializer { *; }
-keepclassmembers class com.forgecircle.core.network.** {
    *** Companion;
}
-keepclasseswithmembers class com.forgecircle.core.network.** {
    kotlinx.serialization.KSerializer serializer(...);
}
