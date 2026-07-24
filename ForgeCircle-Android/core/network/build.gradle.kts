plugins {
    id("forgecircle.android.library")
    id("forgecircle.hilt")
    id("forgecircle.supabase")
}

android {
    namespace = "com.forgecircle.core.network"
}

dependencies {
    implementation(project(":core:common"))
    implementation(project(":core:domain"))

    // Logging
    implementation(libs.timber)

    // Coroutines
    implementation(libs.kotlinx.coroutines.core)

    // Serialization
    implementation(libs.kotlinx.serialization.json)

    // Testing
    testImplementation(libs.junit)
    testImplementation(libs.mockk)
    testImplementation(libs.turbine)
    testImplementation(libs.truth)
    testImplementation(libs.kotlinx.coroutines.test)
}
