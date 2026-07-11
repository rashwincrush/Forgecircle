plugins {
    id("forgecircle.android.library")
    id("forgecircle.hilt")
}

android {
    namespace = "com.forgecircle.core.datastore"
}

dependencies {
    // AndroidX
    implementation(libs.androidx.core.ktx)

    // DataStore
    implementation(libs.datastore.preferences)

    // KotlinX
    implementation(libs.kotlinx.coroutines.core)

    // Logging
    implementation(libs.timber)

    // Testing
    testImplementation(libs.junit)
    testImplementation(libs.mockk)
    testImplementation(libs.truth)
    testImplementation(libs.kotlinx.coroutines.test)
}
