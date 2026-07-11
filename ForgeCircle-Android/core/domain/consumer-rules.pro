# Consumer ProGuard rules for :core:domain
# This module contains pure Kotlin domain models, repository interfaces, and use cases.
# Keep all @Serializable data classes and their fields.

-keepattributes *Annotation*
-keepattributes Signature

# Keep all domain models (annotated with @Serializable)
-keep @kotlinx.serialization.Serializable class * {
    * <fields>;
}
-keepclassmembers class * {
    @kotlinx.serialization.SerialName <fields>;
}

# Keep repository interfaces and use case classes
-keep class com.forgecircle.core.domain.repository.** { *; }
-keep class com.forgecircle.core.domain.usecase.** { *; }
-keep class com.forgecircle.core.domain.model.** { *; }
