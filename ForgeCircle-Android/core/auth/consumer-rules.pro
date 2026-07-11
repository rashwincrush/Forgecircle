# Consumer ProGuard rules for :core:auth
-keep class com.forgecircle.core.auth.** { *; }
-keepclassmembers class com.forgecircle.core.auth.** {
    @javax.inject.Inject <methods>;
}
