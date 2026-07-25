plugins {
    id("forgecircle.android.application")
    id("forgecircle.android.compose")
    id("forgecircle.hilt")
    id("forgecircle.supabase")
}

android {
    namespace = "com.forgecircle.app"

    defaultConfig {
        applicationId = "com.forgecircle.app"
        versionCode = 1
        versionName = "1.0.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        vectorDrawables.useSupportLibrary = true
        resourceConfigurations.addAll(listOf("en", "hi", "ar", "ta", "bn"))

        // Supabase config — injected via gradle.properties or CI secrets
        buildConfigField(
            "String",
            "SUPABASE_URL",
            "\"${project.findProperty("SUPABASE_URL") ?: System.getenv("SUPABASE_URL") ?: "https://sjksibkuxvduuuvakwqx.supabase.co"}\"",
        )
        buildConfigField(
            "String",
            "SUPABASE_ANON_KEY",
            "\"${project.findProperty("SUPABASE_ANON_KEY") ?: System.getenv("SUPABASE_ANON_KEY") ?: ""}\"",
        )
    }

    buildTypes {
        debug {
            isMinifyEnabled = false
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            // P2-SEC: Explicitly disable debugging in release builds
            isDebuggable = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    buildFeatures {
        buildConfig = true
    }
}

dependencies {
    // Core modules
    implementation(project(":core:common"))
    implementation(project(":core:designsystem"))
    implementation(project(":core:network"))
    implementation(project(":core:domain"))
    implementation(project(":core:auth"))
    implementation(project(":core:database"))
    implementation(project(":core:datastore"))
    implementation(project(":core:data"))

    // Feature modules
    implementation(project(":feature:auth"))
    implementation(project(":feature:dashboard"))
    implementation(project(":feature:directory"))
    implementation(project(":feature:jobs"))
    implementation(project(":feature:mentorship"))
    implementation(project(":feature:events"))
    implementation(project(":feature:groups"))
    implementation(project(":feature:messages"))
    implementation(project(":feature:news"))
    implementation(project(":feature:notifications"))
    implementation(project(":feature:alumnigiving"))
    implementation(project(":feature:profile"))
    implementation(project(":feature:placement"))
    implementation(project(":feature:admin"))
    implementation(project(":feature:company"))

    // AndroidX
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.core.splashscreen)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.hilt.navigation.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)

    // Image
    implementation(libs.coil.compose)
    implementation(libs.coil.network.okhttp)
    implementation(libs.supabase.coil)

    // Logging
    implementation(libs.timber)

    // Sentry
    implementation(libs.sentry.android)

    // WorkManager
    implementation(libs.work.runtime.ktx)
    implementation(libs.hilt.work)
    ksp(libs.hilt.work.compiler)

    // Firebase
    implementation(platform(libs.firebase.bom))
    implementation(libs.firebase.messaging)

    // Testing
    testImplementation(libs.junit)
    testImplementation(libs.mockk)
    testImplementation(libs.turbine)
    testImplementation(libs.truth)
    testImplementation(libs.kotlinx.coroutines.test)
    androidTestImplementation(libs.androidx.junit)
    androidTestImplementation(libs.androidx.espresso.core)
    androidTestImplementation(libs.androidx.compose.ui.test)
    androidTestImplementation(libs.mockk.android)
    debugImplementation(libs.androidx.compose.ui.test.manifest)
}
