plugins {
    id("forgecircle.android.library")
    id("forgecircle.hilt")
    alias(libs.plugins.ksp)
}

android {
    namespace = "com.forgecircle.core.database"

    defaultConfig {
        // P2-SEC: Export Room schema JSON for migration validation
        javaCompileOptions {
            annotationProcessorOptions {
                arguments += mapOf(
                    "room.schemaLocation" to "$projectDir/schemas",
                    "room.incremental" to "true",
                    "room.expandProjection" to "true"
                )
            }
        }
    }

    sourceSets {
        getByName("androidTest").assets.srcDirs("$projectDir/schemas")
    }
}

dependencies {
    implementation(project(":core:domain"))

    // Room
    implementation(libs.room.runtime)
    implementation(libs.room.ktx)
    ksp(libs.room.compiler)

    // P0-SEC: SQLCipher for encrypted Room database at rest
    // P0-SEC: Updated from 4.5.4 to fix CVE-2024-0232 (heap use-after-free)
    implementation("net.zetetic:android-database-sqlcipher:4.5.6")
    implementation("androidx.sqlite:sqlite-ktx:2.3.1")

    // KotlinX
    implementation(libs.kotlinx.coroutines.core)
    implementation(libs.kotlinx.serialization.json)

    // Logging
    implementation(libs.timber)

    // Testing
    testImplementation(libs.junit)
    testImplementation(libs.mockk)
    testImplementation(libs.truth)
    testImplementation(libs.kotlinx.coroutines.test)
    testImplementation(libs.room.testing)
}
