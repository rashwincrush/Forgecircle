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

    // P3-SEC: Encrypted DataStore for sensitive preferences at rest
    implementation("androidx.security:security-crypto:1.1.0-alpha06")
    implementation("com.google.crypto.tink:tink-android:1.12.0")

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
