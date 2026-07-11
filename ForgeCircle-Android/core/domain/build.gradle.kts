plugins {
    id("forgecircle.android.library")
    id("org.jetbrains.kotlin.plugin.serialization")
}

android {
    namespace = "com.forgecircle.core.domain"
}

dependencies {
    // KotlinX
    implementation(libs.kotlinx.serialization.json)
    implementation(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.datetime)

    // Logging
    implementation(libs.timber)

    // Testing
    testImplementation(libs.junit)
    testImplementation(libs.mockk)
    testImplementation(libs.turbine)
    testImplementation(libs.truth)
    testImplementation(libs.kotlinx.coroutines.test)
}
